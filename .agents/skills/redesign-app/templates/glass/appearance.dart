import 'package:flutter/widgets.dart';

import '../res/config_imports.dart';

/// Keeps [AppColors] on the device's light / dark setting.
///
/// The palette is read through static getters, so a change has to reach every
/// element, `const` widgets included: [refresh] marks the whole tree dirty.
abstract final class Appearance {
  static bool get _deviceIsDark =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
      Brightness.dark;

  /// Picks the palette before the first frame.
  static void init() => AppColors.isDark = _deviceIsDark;

  static void refresh(BuildContext context) {
    if (AppColors.isDark == _deviceIsDark) return;
    AppColors.isDark = _deviceIsDark;
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
    context.markNeedsBuild();
  }
}
