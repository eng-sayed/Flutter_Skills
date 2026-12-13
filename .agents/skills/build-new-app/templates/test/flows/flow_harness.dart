// Shared boot for the flow tests: the real routing (`RouterGenerator`,
// `Go.navigatorKey`), EasyLocalization, bot_toast, DI and in-memory storage.
// Only the first testWidgets per process renders reliably with the shared
// navigatorKey, so every flow file runs one testWidgets with sequential steps.
import 'dart:io';

import 'package:bot_toast/bot_toast.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:material_ui/material_ui.dart';
import 'package:<pkg>/src/config/res/config_imports.dart';
import 'package:<pkg>/src/config/themes/app_theme.dart';
import 'package:<pkg>/src/core/navigation/named_routes.dart';
import 'package:<pkg>/src/core/navigation/navigator.dart';
import 'package:<pkg>/src/core/navigation/route_generator.dart';
import 'package:<pkg>/src/core/network/cache/cache_config.dart';
import 'package:<pkg>/src/core/network/offline/offline_queue_manager.dart';
import 'package:<pkg>/src/core/widgets/kit/kit.dart';
import 'package:<pkg>/src/core/shared/service_locators/setup_service_locators.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Size flowSize = Size(375, 812);

Future<void> _loadFonts() async {
  final loader = FontLoader('<FontFamily>');
  for (final w in ['Light', 'Regular', 'Medium', 'Bold', 'Black']) {
    loader.addFont(rootBundle.load('assets/fonts/<FontFamily>-$w.otf'));
  }
  await loader.load();
}

/// One-time process setup; call from `setUpAll`.
Future<void> bootFlowEnvironment({
  Map<String, String> secure = const {},
}) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues(Map.of(secure));
  await EasyLocalization.ensureInitialized();
  await _loadFonts();
  await CacheConfig.init();
  Hive.init(Directory.systemTemp.createTempSync('flows_hive').path);
  if (!injector.isRegistered<OfflineQueueManager>()) setUpServiceLocator();
  await OfflineQueueManager().init();
}

Widget flowApp({
  NamedRoutes initial = NamedRoutes.splash,
  Object? arguments,
  Locale locale = const Locale('ar'),
}) => EasyLocalization(
  supportedLocales: const [Locale('ar'), Locale('en')],
  path: 'assets/translations',
  startLocale: locale,
  fallbackLocale: const Locale('ar'),
  saveLocale: false,
  child: ScreenUtilInit(
    designSize: flowSize,
    builder: (context, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: Go.navigatorKey,
      theme: AppTheme.light,
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: [
        ...GlobalMaterialLocalizations.delegates,
        ...context.localizationDelegates,
      ],
      navigatorObservers: [BotToastNavigatorObserver()],
      builder: (context, child) => BotToastInit()(context, child),
      onGenerateRoute: RouterGenerator.getRoute,
      onGenerateInitialRoutes: (_) => [
        RouterGenerator.getRoute(
          RouteSettings(name: initial.routeName, arguments: arguments),
        ),
      ],
    ),
  ),
);

SemanticsHandle? _semantics;

/// Pumps [flowApp] at the Figma frame size and lets it load.
Future<void> launch(
  WidgetTester tester, {
  NamedRoutes initial = NamedRoutes.splash,
  Object? arguments,
}) async {
  tester.view.physicalSize = flowSize * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  _semantics = tester.ensureSemantics();
  await tester.pumpWidget(flowApp(initial: initial, arguments: arguments));
  await settle(tester);
}

/// Lets real async work (asset bundle, mock latency) and animations run
/// without `pumpAndSettle` (the app has infinite animations).
Future<void> settle(WidgetTester tester, {int rounds = 4}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Taps the first hit-testable match of [finder] and settles.
Future<void> tapOn(WidgetTester tester, Finder finder, {int rounds = 4}) async {
  await scrollTo(tester, finder);
  expect(finder, findsWidgets, reason: 'nothing found for $finder');
  if (finder.hitTestable().evaluate().isEmpty) {
    // Centre it in its scrollable so pinned headers / bottom bars don't
    // cover it.
    final element = finder.evaluate().first;
    if (Scrollable.maybeOf(element) != null) {
      await tester.runAsync(() async {});
      Scrollable.ensureVisible(element, alignment: 0.5);
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  final target = finder.hitTestable();
  expect(target, findsWidgets, reason: 'nothing tappable for $finder');
  await tester.tap(target.first, warnIfMissed: false);
  await settle(tester, rounds: rounds);
}

/// Name of the route currently on top of the root navigator.
String? topRoute() {
  String? name;
  Go.navigatorKey.currentState?.popUntil((route) {
    name = route.settings.name;
    return true;
  });
  return name;
}

void expectRoute(NamedRoutes route) =>
    expect(topRoute(), route.routeName, reason: 'expected ${route.name}');

/// Disposes the tree so periodic timers (OTP countdown, motion) stop.
Future<void> tearDownApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 3));
  _semantics?.dispose();
  _semantics = null;
}

/// Pumps (fake + real time) until [route] is on top, then asserts it.
Future<void> waitForRoute(
  WidgetTester tester,
  NamedRoutes route, {
  int maxRounds = 30,
}) async {
  for (var i = 0; i < maxRounds && topRoute() != route.routeName; i++) {
    await settle(tester, rounds: 1);
  }
  await settle(tester);
  expectRoute(route);
}

/// Taps the pinned header's back button (kit `HeaderBackButton`).
Future<void> tapBack(WidgetTester tester) =>
    tapOn(tester, find.byType(HeaderBackButton));

/// `Semantics(label: …)` widgets, built or not in the semantics tree.
Finder byLabel(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
  description: 'Semantics("$label")',
);

/// Scrolls the visible vertical list until [finder] is built (lazy lists).
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isNotEmpty) return;
  final vertical = find
      .byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      )
      .hitTestable();
  if (vertical.evaluate().isEmpty) return;
  for (final dy in [-200.0, 200.0]) {
    for (var i = 0; i < 15 && finder.evaluate().isEmpty; i++) {
      await tester.drag(vertical.first, Offset(0, dy));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }
}
