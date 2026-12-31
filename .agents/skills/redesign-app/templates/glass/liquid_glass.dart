import 'package:flutter/material.dart';

import '../../../config/res/config_imports.dart';
import 'glass_backdrop.dart';
import 'glass_rim_painter.dart';

/// A sheet of Liquid Glass: what lies behind it is blurred, livelier and bent
/// at the rim, with light caught along the edge.
///
/// For controls and navigation that float over the content (bars, round
/// buttons, sheets). Cards inside a list are content, not glass: a blur per
/// row is costly and stacks glass on glass; they use `GlassCard`.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.radius,
    this.tint,
    this.blur = 5,
    this.refraction = 14,
    this.hasShadow = true,
    this.rimStrength = 1,
  });

  final Widget child;

  /// Null draws a capsule.
  final double? radius;

  /// Null is the neutral glass of the current appearance.
  final Color? tint;
  final double blur;
  final double refraction;
  final bool hasShadow;

  /// Brightness of the lit edge; dark tints need less of it.
  final double rimStrength;

  static const double _capsule = 999;

  @override
  Widget build(BuildContext context) {
    final double corner = radius ?? _capsule;
    final Color base = tint ?? AppColors.glass;
    // Asked for more contrast: keep the shape, drop most of the see-through.
    final Color fill = MediaQuery.highContrastOf(context)
        ? base.withValues(alpha: 0.95)
        : base;

    return CustomPaint(
      painter: hasShadow
          ? GlassShadowPainter(radius: corner, color: AppColors.glassShadow)
          : null,
      foregroundPainter: GlassRimPainter(
        radius: corner,
        isDark: AppColors.isDark,
        strength: rimStrength,
      ),
      child: GlassBackdrop(
        radius: corner,
        blur: blur,
        tint: fill,
        refraction: refraction,
        child: child,
      ),
    );
  }
}
