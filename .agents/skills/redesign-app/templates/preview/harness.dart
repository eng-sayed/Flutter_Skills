// Renders the app's real screens with a fake server: no device, no account and
// no network. Built for apps made from clean_arch_base; lines marked ADAPT are
// the ones that differ between projects.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bot_toast/bot_toast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection, tr;
import 'package:file/local.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart' as cache;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:<pkg>/src/config/language/languages.dart';
import 'package:<pkg>/src/config/res/config_imports.dart';
import 'package:<pkg>/src/core/navigation/navigator.dart';
import 'package:<pkg>/src/core/navigation/route_generator.dart';
import 'package:<pkg>/src/core/network/cache/cache_config.dart';
import 'package:<pkg>/src/core/network/cubits/connectivity_cubit.dart';
import 'package:<pkg>/src/core/network/cubits/offline_queue_cubit.dart';
import 'package:<pkg>/src/core/network/dio_client.dart';
import 'package:<pkg>/src/core/network/offline/offline_queue_manager.dart';
import 'package:<pkg>/src/core/shared/cubits/user_cubit/user_cubit.dart';
import 'package:<pkg>/src/core/shared/models/user_model.dart';
import 'package:<pkg>/src/core/shared/service_locators/setup_service_locators.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data.dart';
import 'hook.dart';
import 'plugins.dart';

/// Logical size of the previewed phone, and its pixel ratio. Captures use the
/// same ratio: Impeller draws a backdrop shader wrongly at any other one.
const Size phone = Size(440, 956);
const double ratio = 1.5;

class Shot {
  Shot(
    this.name,
    this.build, {
    this.state = PreviewState.full,
    this.guest = false,
    this.scroll = 0,
    this.after,
  });

  final String name;
  final Widget Function() build;
  final PreviewState state;
  final bool guest;

  /// Scroll offset before the capture.
  final double scroll;

  /// Taps or typing before the capture.
  final Future<void> Function(WidgetTester t)? after;

  /// Whether the probes, which start from the screen as it opens, can use it.
  bool get isPlain => after == null && scroll == 0;
}

/// Answers every request from [fake] and keeps what the app sent.
class FakeAdapter implements HttpClientAdapter {
  static final Set<String> missing = {};
  static final List<String> sent = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    // ADAPT: the prefix of this API.
    final String path = options.uri.path.replaceFirst(
      RegExp(r'^/api/(v\d+/)?'),
      '',
    );
    if (options.method != 'GET') {
      final Object? data = options.data;
      final Object? body = data is FormData
          ? {
              for (final e in data.fields) e.key: e.value,
              for (final f in data.files) f.key: 'file',
            }
          : data;
      sent.add('${options.method} $path $body');
    }
    if (previewState == PreviewState.error && options.method == 'GET') {
      return _json(500, {
        'key': 'fail',
        'msg': tr('حدث خطأ في الخادم', 'Server error'),
      });
    }
    final dynamic data = fake(path, options.method, options.uri.queryParameters);
    if (data == null) missing.add(path);
    return _json(200, {
      'key': 'success',
      'msg': '',
      'data': data ?? <String, dynamic>{},
    });
  }

  ResponseBody _json(int status, Map<String, dynamic> body) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
}

/// Serves a drawn picture for every image address.
class _FakeCache implements cache.ImageCacheManager {
  _FakeCache(this.directory);

  final Directory directory;

  @override
  Stream<cache.FileResponse> getImageFile(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
    int? maxHeight,
    int? maxWidth,
  }) => getFileStream(url);

  @override
  Stream<cache.FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) async* {
    yield cache.FileInfo(
      const LocalFileSystem().file(
        '${directory.path}/${url.hashCode.abs() % 6}.png',
      ),
      cache.FileSource.Cache,
      DateTime(2100),
      url,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<Directory> _drawPictures() async {
  final Directory dir = Directory.systemTemp.createTempSync('preview_img');
  for (var i = 0; i < 6; i++) {
    final recorder = ui.PictureRecorder();
    final Color color = HSLColor.fromAHSL(1, i * 57.0, .4, .62).toColor();
    ui.Canvas(recorder)
      ..drawColor(color, BlendMode.src)
      ..drawCircle(const Offset(200, 150), 90, Paint()..color = Colors.white38);
    final image = await recorder.endRecording().toImage(400, 400);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('${dir.path}/$i.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  }
  return dir;
}

/// Loads the app's fonts; without them text renders as boxes. A file of the
/// same name in test/preview/fonts wins (see scripts/merge_latin.py).
Future<void> _loadFonts() async {
  const String assets = 'build/unit_test_assets';
  final List<dynamic> manifest =
      jsonDecode(await File('$assets/FontManifest.json').readAsString())
          as List;
  for (final family in manifest) {
    final loader = FontLoader(family['family'] as String);
    for (final font in family['fonts'] as List) {
      final String asset = Uri.decodeFull(font['asset'] as String);
      final String base = asset.split('/').last.split('.').first;
      final merged = File('test/preview/fonts/$base.ttf');
      final file = merged.existsSync() ? merged : File('$assets/$asset');
      loader.addFont(file.readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await loader.load();
  }
}

/// Stops plain HTTP. Sockets opened by plugins or packages get past this, so
/// runs also go through scripts/nonet.sh.
class _NoNet extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (uri, _, _) =>
            throw SocketException('preview: blocked ${uri.host}');
}

Future<void> boot() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  // Silent plugins. A plugin that still complains shows up as an ISSUE.
  for (final channel in [
    'plugins.it_nomads.com/flutter_secure_storage',
    'dev.fluttercommunity.plus/connectivity',
    'dev.fluttercommunity.plus/package_info',
    'plugins.flutter.io/path_provider',
    'flutter.baseflow.com/geolocator',
    'flutter.baseflow.com/permissions/methods',
    'dexterous.com/flutter/local_notifications',
  ]) {
    messenger.setMockMethodCallHandler(MethodChannel(channel), (call) async {
      final String method = call.method;
      if (method == 'check') return ['wifi'];
      if (method == 'readAll') return <String, String>{};
      if (method == 'getAll') {
        return {
          'appName': 'preview',
          'packageName': 'preview',
          'version': '1.0.0',
          'buildNumber': '1',
        };
      }
      if (method.startsWith('getApplication') || method.startsWith('getTemp')) {
        return Directory.systemTemp.path;
      }
      return null;
    });
  }
  HttpOverrides.global = _NoNet();
  Hive.init(Directory.systemTemp.createTempSync('preview_hive').path);
  await setUpPlugins(messenger);
  await EasyLocalization.ensureInitialized();
  await _loadFonts();
  await CacheConfig.init();
  await OfflineQueueManager().init();
  setUpServiceLocator();
  CachedNetworkImageProvider.defaultCacheManager = _FakeCache(
    await _drawPictures(),
  );
  final Dio dio = DioClient().dio;
  dio.httpClientAdapter = FakeAdapter();
  // Retries would keep the error state on its loader.
  dio.interceptors.removeWhere(
    (i) => RegExp('Log|Cache|Retry').hasMatch(i.runtimeType.toString()),
  );
}

Widget previewApp({required String lang, Key? key}) => EasyLocalization(
  key: key,
  supportedLocales: Languages.supportLocales,
  path: 'assets/translations',
  fallbackLocale: Locale(lang),
  startLocale: Locale(lang),
  saveLocale: false,
  // ADAPT: mirror app.dart (design size, providers, delegates).
  child: Builder(
    builder: (context) => ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (_, _) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: injector<UserCubit>()),
          BlocProvider.value(value: injector<ConnectivityCubit>()),
          BlocProvider.value(value: injector<OfflineQueueCubit>()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          navigatorKey: Go.navigatorKey,
          navigatorObservers: [BotToastNavigatorObserver()],
          builder: BotToastInit(),
          theme: previewTheme(),
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          onGenerateRoute: RouterGenerator.getRoute,
          home: const SizedBox(),
        ),
      ),
    ),
  ),
);

void setView(WidgetTester t, {bool dark = false}) {
  t.view.physicalSize = phone * ratio;
  t.view.devicePixelRatio = ratio;
  const padding = FakeViewPadding(top: 62 * ratio, bottom: 34 * ratio);
  t.view.padding = padding;
  t.view.viewPadding = padding;
  t.platformDispatcher.platformBrightnessTestValue = dark
      ? Brightness.dark
      : Brightness.light;
  setDark(dark);
}

/// Lets real futures finish and moves the clock. `pumpAndSettle` never returns
/// on a screen with a spinner.
Future<void> tick(WidgetTester t, int times) async {
  for (var i = 0; i < times; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await t.pump(const Duration(milliseconds: 150));
  }
}

/// The largest vertical scroll view on screen.
ScrollPosition? mainScroll() {
  ScrollPosition? best;
  final found = find
      .byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      )
      .hitTestable();
  for (final e in found.evaluate()) {
    final p = ((e as StatefulElement).state as ScrollableState).position;
    if (best == null || p.viewportDimension > best.viewportDimension) best = p;
  }
  return best;
}

/// Starts the app clean and opens [shot] on top of an empty first route.
/// Must run inside `runAsync`. The key's context is null once it is closed.
Future<GlobalKey> openShot(
  WidgetTester t,
  Shot shot, {
  String lang = 'ar',
  Widget Function(Widget app)? wrap,
  bool material = false,
}) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 4));
  previewState = shot.state;
  if (shot.guest) {
    await injector<UserCubit>().logout();
  } else {
    await injector<UserCubit>().setUserLoggedIn(
      user: UserModel.fromJson(user),
      token: 't',
    );
  }
  final Widget app = previewApp(lang: lang, key: UniqueKey());
  await t.pumpWidget(wrap?.call(app) ?? app);
  await tick(t, 4);
  await beforeScreen();
  final key = GlobalKey();
  Widget page(BuildContext _) => KeyedSubtree(key: key, child: shot.build());
  Go.navigatorKey.currentState!.push(
    material
        ? MaterialPageRoute<void>(builder: page)
        : PageRouteBuilder<void>(
            pageBuilder: (context, _, _) => page(context),
            transitionDuration: Duration.zero,
          ),
  );
  await tick(t, 11);
  return key;
}

/// Closes everything and lets pending timers run out.
Future<void> closeAll(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 4));
}

const String _only = String.fromEnvironment('ONLY');

/// The shots of one parallel part, narrowed by --dart-define=ONLY=regexp.
Iterable<Shot> pick(List<Shot> shots, int part, int of) sync* {
  for (final (int i, Shot s) in shots.indexed) {
    if (i % of == part && RegExp(_only).hasMatch(s.name)) yield s;
  }
}

/// Writes `build/preview/MODE/NAME.png` for each shot. Layout errors are
/// printed as ISSUE, unanswered requests as MISSING.
void runShots(List<Shot> shots, String mode, {int part = 0, int of = 1}) {
  final [lang, look] = mode.split('-');
  final bool dark = look == 'dark';
  setUpAll(boot);
  for (final shot in pick(shots, part, of)) {
    testWidgets('${shot.name} $mode', (t) async {
      final issues = <String>{};
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        final String message = d.exceptionAsString().split('\n').first;
        if (message.contains('MissingPlugin')) return;
        final where = RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch('$d')?[0];
        issues.add('$message @ ${where ?? d.context}');
      };
      debugDisableShadows = false;
      setView(t, dark: dark);
      final boundary = GlobalKey();
      await t.runAsync(() async {
        try {
          await openShot(
            t,
            shot,
            lang: lang,
            wrap: (app) => RepaintBoundary(key: boundary, child: app),
          );
          if (shot.after != null) {
            await shot.after!(t);
            await tick(t, 8);
          }
          if (shot.scroll > 0) {
            final p = mainScroll();
            p?.jumpTo(shot.scroll.clamp(0, p.maxScrollExtent));
            await tick(t, 5);
          }
        } catch (e) {
          issues.add('$e'.split('\n').first);
        }
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: ratio);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/preview/$mode/${shot.name}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
        await closeAll(t);
      });
      debugDisableShadows = true;
      FlutterError.onError = old;
      t.takeException();
      for (final issue in issues) {
        debugPrint('ISSUE ${shot.name} $mode: $issue');
      }
      t.view.reset();
      t.platformDispatcher.clearPlatformBrightnessTestValue();
    });
  }
  tearDownAll(() {
    if (FakeAdapter.missing.isNotEmpty) {
      debugPrint('MISSING ${FakeAdapter.missing}');
    }
  });
}
