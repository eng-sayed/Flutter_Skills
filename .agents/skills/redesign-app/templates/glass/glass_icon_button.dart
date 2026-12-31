import 'package:flutter/material.dart';

import '../../../config/res/config_imports.dart';
import 'glass_press.dart';
import 'liquid_glass.dart';

/// Round glass control holding one icon (back, search, share, …).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.child,
    this.onTap,
    this.size,
    this.tint,
  });

  final Widget child;

  /// Null when [child] handles its own taps.
  final VoidCallback? onTap;
  final double? size;
  final Color? tint;

  static double get defaultSize => AppSize.sW40;

  @override
  Widget build(BuildContext context) {
    final double side = size ?? defaultSize;
    return GlassPress(
      scale: 1.12,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: LiquidGlass(
          tint: tint,
          refraction: 8,
          child: SizedBox.square(
            dimension: side,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
