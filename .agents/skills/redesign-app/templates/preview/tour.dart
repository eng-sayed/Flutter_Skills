// Films a walk through the app's real screens, frame by frame. The clock is
// the test's, so the video is smooth however slow the computer is.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:<pkg>/src/config/res/config_imports.dart';
import 'package:<pkg>/src/core/navigation/navigator.dart';
import 'package:<pkg>/src/core/shared/cubits/user_cubit/user_cubit.dart';
import 'package:<pkg>/src/core/shared/models/user_model.dart';
import 'package:<pkg>/src/core/shared/service_locators/setup_service_locators.dart';

import 'data.dart';
import 'harness.dart';

const int _fps = 30;

class Tour {
  Tour(this.t, this._video, this._boundary);

  final WidgetTester t;
  final IOSink _video;
  final GlobalKey _boundary;
  final ValueNotifier<Offset?> _finger = ValueNotifier(null);
  final Set<String> misses = {};
  int _frames = 0;

  double get seconds => _frames / _fps;
  NavigatorState get _navigator => Go.navigatorKey.currentState!;

  Future<void> _frame() async {
    await t.pump(const Duration(microseconds: 1000000 ~/ _fps));
    final render =
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    _video.add(data!.buffer.asUint8List());
    if (++_frames % 8 == 0) await _video.flush();
  }

  Future<void> hold(double seconds) async {
    for (var i = 0; i < seconds * _fps; i++) {
      await _frame();
    }
  }

  /// Lets requests finish off camera.
  Future<void> _load() async {
    for (var i = 0; i < 8; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
      await t.pump(const Duration(milliseconds: 20));
    }
  }

  /// Replaces everything with [page].
  Future<void> root(Widget page, {double stay = 1.4}) async {
    _navigator.pushAndRemoveUntil(
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
      (_) => false,
    );
    await _load();
    await hold(.4 + stay);
  }

  Future<void> open(Widget page, {double stay = 1.3}) async {
    _navigator.push(CupertinoPageRoute<void>(builder: (_) => page));
    await _load();
    await hold(.55 + stay);
  }

  Future<void> back() async {
    _navigator.pop();
    await hold(.5);
  }

  Future<void> scroll(double by, {double seconds = 1.1}) async {
    final p = mainScroll();
    if (p == null) return;
    final from = p.pixels;
    final to = (from + by).clamp(p.minScrollExtent, p.maxScrollExtent);
    final steps = (seconds * _fps).round();
    for (var i = 1; i <= steps; i++) {
      p.jumpTo(from + (to - from) * Curves.easeInOutCubic.transform(i / steps));
      await _frame();
    }
    await hold(.5);
  }

  Future<void> tap(Finder target, {double stay = 1}) async {
    if (target.evaluate().isEmpty) {
      misses.add('$target');
      return;
    }
    final at = t.getCenter(target.last);
    _finger.value = at;
    await hold(.25);
    await t.tapAt(at);
    _finger.value = null;
    await _load();
    await hold(.4 + stay);
  }
}

/// `flutter test … tour_test.dart --dart-define=SEG=ar-light --dart-define=OUT=/abs/file.mp4`
/// One run per segment; scripts/film.sh runs them and joins the parts.
void runTour(Future<void> Function(Tour tour, String lang, bool dark) script) {
  const segment = String.fromEnvironment('SEG', defaultValue: 'ar-light');
  const out = String.fromEnvironment('OUT');
  setUpAll(boot);
  testWidgets('tour $segment', (t) async {
    final [lang, look] = segment.split('-');
    final errors = <String>{};
    final old = FlutterError.onError;
    FlutterError.onError = (d) =>
        errors.add(d.exceptionAsString().split('\n').first);
    debugDisableShadows = false;
    setView(t, dark: look == 'dark');
    await t.runAsync(() async {
      final Size size = phone * ratio;
      final ffmpeg = await Process.start('ffmpeg', [
        ...['-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgba'],
        ...['-s', '${size.width.round()}x${size.height.round()}'],
        ...['-r', '$_fps', '-i', '-', '-c:v', 'libx264', '-crf', '21'],
        ...['-preset', 'veryfast', '-pix_fmt', 'yuv420p'],
        ...['-movflags', '+faststart', out],
      ]);
      ffmpeg.stderr.listen(stderr.add);
      final boundary = GlobalKey();
      final tour = Tour(t, ffmpeg.stdin, boundary);
      previewState = PreviewState.full;
      await injector<UserCubit>().setUserLoggedIn(
        user: UserModel.fromJson(user),
        token: 't',
      );
      await t.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: Directionality(
            textDirection: ui.TextDirection.ltr,
            child: Stack(
              children: [
                previewApp(lang: lang),
                _Finger(at: tour._finger),
              ],
            ),
          ),
        ),
      );
      await tick(t, 6);
      try {
        await script(tour, lang, look == 'dark');
      } catch (e) {
        errors.add('$e'.split('\n').first);
      }
      await ffmpeg.stdin.flush();
      await ffmpeg.stdin.close();
      final code = await ffmpeg.exitCode;
      debugPrint('FILM $segment ${tour.seconds.round()}s ffmpeg=$code');
      for (final m in tour.misses) {
        debugPrint('MISS $segment $m');
      }
      await closeAll(t);
    });
    FlutterError.onError = old;
    debugDisableShadows = true;
    t.takeException();
    for (final e in errors) {
      debugPrint('ISSUE $segment $e');
    }
    t.view.reset();
    t.platformDispatcher.clearPlatformBrightnessTestValue();
  }, timeout: const Timeout(Duration(minutes: 15)));
}

class _Finger extends StatelessWidget {
  const _Finger({required this.at});

  final ValueNotifier<Offset?> at;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Offset?>(
    valueListenable: at,
    builder: (_, o, _) => o == null
        ? const SizedBox.shrink()
        : Positioned(
            left: o.dx - 22,
            top: o.dy - 22,
            child: IgnorePointer(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x66888888),
                  border: Border.all(color: const Color(0xAAFFFFFF), width: 2),
                ),
              ),
            ),
          ),
  );
}
