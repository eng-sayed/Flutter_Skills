import 'package:flutter/material.dart';

import '../../../config/res/config_imports.dart';
import '../../../config/themes/app_theme.dart';

/// Content panel: a translucent sheet with a lit edge and a soft shadow.
///
/// It has the look of glass without a blur of its own, so any number of them
/// can sit in a list; the real [LiquidGlass] is kept for what floats above.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.radius,
    this.color,
    this.clip = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? radius;
  final Color? color;
  final bool clip;

  /// The same surface for containers that need their own layout.
  static BoxDecoration decoration({
    double? radius,
    BorderRadius? borderRadius,
    Color? color,
    Color? rim,
    bool hasShadow = true,
  }) => BoxDecoration(
    color: color ?? AppColors.glassCard,
    borderRadius:
        borderRadius ?? BorderRadius.circular(radius ?? AppTheme.radius),
    // Drawn just outside the box, so the rim takes no room from the content.
    border: Border.all(
      color: rim ?? AppColors.glassCardRim,
      strokeAlign: BorderSide.strokeAlignOutside,
    ),
    boxShadow: hasShadow
        ? [
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ]
        : null,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      decoration: decoration(radius: radius, color: color),
      child: child,
    );
  }
}
