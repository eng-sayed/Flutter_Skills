import 'package:flutter/material.dart';

import '../../../config/res/config_imports.dart';
import 'glass_edge.dart';

/// Pull-to-refresh whose spinner starts below the floating header instead of
/// behind it.
class GlassRefresh extends StatelessWidget {
  const GlassRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color,
    this.backgroundColor,
    this.displacement = 40,
  });

  final RefreshCallback onRefresh;
  final Widget child;
  final Color? color;
  final Color? backgroundColor;
  final double displacement;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      edgeOffset: context.topInset,
      color: color ?? AppColors.brand,
      backgroundColor: backgroundColor ?? AppColors.card,
      displacement: displacement,
      child: child,
    );
  }
}
