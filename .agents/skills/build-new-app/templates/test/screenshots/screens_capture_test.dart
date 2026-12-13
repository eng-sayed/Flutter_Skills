// Renders every screen at the Figma frame size (375×812) into
// test/screenshots/out/*.png for side-by-side review against Figma.
// Run: test/screenshots/capture.sh [name …]  (one process per screen)
@Tags(['capture'])
library;

import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:<pkg>/src/config/themes/app_theme.dart';
import 'package:<pkg>/src/core/navigation/navigator.dart';
import 'package:<pkg>/src/core/navigation/route_generator.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _size = Size(375, 812);
final _only = Platform.environment['SHOT'];

Future<void> _loadFonts() async {
  final loader = FontLoader('<FontFamily>');
  for (final w in ['Light', 'Regular', 'Medium', 'Bold', 'Black']) {
    loader.addFont(rootBundle.load('assets/fonts/<FontFamily>-$w.otf'));
  }
  await loader.load();
}

final _shotKey = GlobalKey();

Widget _app(Widget home, Locale locale) => RepaintBoundary(
  key: _shotKey,
  child: EasyLocalization(
    supportedLocales: const [Locale('ar'), Locale('en')],
    path: 'assets/translations',
    startLocale: locale,
    fallbackLocale: const Locale('ar'),
    saveLocale: false,
    child: ScreenUtilInit(
      designSize: _size,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: Go.navigatorKey,
        theme: AppTheme.light,
        locale: locale,
        supportedLocales: context.supportedLocales,
        // material_ui / cupertino_ui ship their own MaterialLocalizations types;
        // easy_localization only registers the flutter_localizations ones,
        // so without these TextField & co. throw "No MaterialLocalizations".
        localizationsDelegates: [
          ...GlobalMaterialLocalizations.delegates,
          ...context.localizationDelegates,
        ],
        onGenerateRoute: RouterGenerator.getRoute,
        home: home,
      ),
    ),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
  // Decode every image/svg in the tree before capturing.
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await tester.pump(const Duration(seconds: 1));
}

typedef _Shot = ({
  String name,
  Widget Function() build,
  Future<void> Function(WidgetTester)? then,
});

// One entry per screen/state. `then` drives taps or tab switches before the
// capture. Import each screen from its feature (export-shim view file).
final List<_Shot> _shots = [
  // (name: 'login', build: () => const LoginScreen(), then: null),
  // (name: 'checks', build: () => const MainShellScreen(),
  //   then: (t) => MainShellController.goTo(MainTab.checks)),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    await _loadFonts();
  });

  for (final shot in _shots) {
    if (_only != null && !_only!.split(',').contains(shot.name)) continue;
    testWidgets(shot.name, (tester) async {
      tester.view.physicalSize = _size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(shot.build(), const Locale('ar')));
      await _settle(tester);
      if (shot.then != null) {
        await shot.then!(tester);
        await _settle(tester);
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('out/${shot.name}.png'),
      );
    });
  }
}
