import 'package:flutter/material.dart';

import '../../../config/res/config_imports.dart';

/// The page behind the content: the plain background with three soft pools of
/// the brand's light, so the glass above always has something to bend.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _GlowPainter(
          page: AppColors.scaffoldBackground,
          glows: [
            AppColors.glowBrand,
            AppColors.glowAccent,
            AppColors.glowGold,
          ],
          isRtl: Directionality.of(context) == TextDirection.rtl,
        ),
        child: child ?? const SizedBox.expand(),
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  const _GlowPainter({
    required this.page,
    required this.glows,
    required this.isRtl,
  });

  final Color page;
  final List<Color> glows;
  final bool isRtl;

  /// Centre (as a fraction of the page, from the start edge) and radius (as a
  /// fraction of its width) of each pool.
  static const List<(double, double, double)> _pools = [
    (0.05, 0.02, 0.95),
    (1.05, 0.42, 0.85),
    (0.1, 1.05, 0.75),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = page);
    for (final (int i, (double x, double y, double r)) in _pools.indexed) {
      final Offset center = Offset(
        size.width * (isRtl ? 1 - x : x),
        size.height * y,
      );
      final Rect circle = Rect.fromCircle(
        center: center,
        radius: size.width * r,
      );
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = RadialGradient(
            colors: [glows[i], glows[i].withValues(alpha: 0)],
          ).createShader(circle),
      );
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      old.page != page || old.isRtl != isRtl;
}
