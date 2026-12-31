import 'package:<pkg>/src/config/res/config_imports.dart';
import 'package:<pkg>/src/config/themes/appearance.dart';
import 'package:<pkg>/src/core/widgets/glass/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

class _Swatch extends StatelessWidget {
  const _Swatch();

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: AppColors.scaffoldBackground);
}

class _Root extends StatefulWidget {
  const _Root({required this.child});

  final Widget child;

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Appearance.init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => Appearance.refresh(context);

  @override
  Widget build(BuildContext context) => ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, _) => MaterialApp(home: Scaffold(body: widget.child)),
  );
}

void main() {
  tearDown(() => AppColors.isDark = false);

  testWidgets('a device appearance change reaches const widgets', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(const _Root(child: _Swatch()));
    Color color() => tester
        .widget<ColoredBox>(
          find.descendant(
            of: find.byType(_Swatch),
            matching: find.byType(ColoredBox),
          ),
        )
        .color;
    final Color light = color();

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pump();

    expect(AppColors.isDark, isTrue);
    expect(color(), isNot(light));
    expect(color(), AppColors.scaffoldBackground);
  });

  testWidgets('segments report the tapped index', (tester) async {
    int? picked;
    await tester.pumpWidget(
      _Root(
        child: GlassSegments(
          labels: const ['one', 'two', 'three'],
          selectedIndex: 0,
          onChanged: (index) => picked = index,
        ),
      ),
    );
    await tester.tap(find.text('three'));
    expect(picked, 2);
  });

  testWidgets('a glass button passes its tap through', (tester) async {
    int taps = 0;
    await tester.pumpWidget(
      _Root(
        child: Center(
          child: GlassIconButton(
            onTap: () => taps++,
            child: const Icon(Icons.search),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(GlassIconButton));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
}
