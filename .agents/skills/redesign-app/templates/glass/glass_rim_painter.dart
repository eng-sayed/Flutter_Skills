import 'package:flutter/material.dart';

/// The light a glass edge catches: bright where it faces the light (top start
/// corner), dim along the sides and lit again on the far corner.
class GlassRimPainter extends CustomPainter {
  const GlassRimPainter({
    required this.radius,
    required this.isDark,
    this.strength = 1,
  });

  final double radius;
  final bool isDark;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final double corner = radius.clamp(0, size.shortestSide / 2);
    final RRect edge = RRect.fromRectAndRadius(
      rect.deflate(0.5),
      Radius.circular(corner),
    );

    Color light(double alpha) => Colors.white.withValues(
      alpha: (alpha * strength * (isDark ? 0.55 : 1)).clamp(0, 1),
    );

    // Soft glow just inside the rim, from the thickness of the glass.
    canvas
      ..save()
      ..clipRRect(edge)
      ..drawRRect(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3)
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [light(0.55), light(0.05), light(0.3)],
          ).createShader(rect),
      )
      ..restore()
      ..drawRRect(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [light(1), light(0.25), light(0.2), light(0.85)],
            stops: const [0, 0.35, 0.65, 1],
          ).createShader(rect),
      );
  }

  @override
  bool shouldRepaint(GlassRimPainter old) =>
      old.radius != radius || old.isDark != isDark || old.strength != strength;
}

/// Shadow around a translucent shape. A plain [BoxShadow] would also darken
/// the inside, which shows through glass.
class GlassShadowPainter extends CustomPainter {
  const GlassShadowPainter({
    required this.radius,
    required this.color,
    this.blur = 14,
    this.offset = const Offset(0, 6),
  });

  final double radius;
  final Color color;
  final double blur;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final RRect shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(radius.clamp(0, size.shortestSide / 2)),
    );
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(blur * 3 + offset.distance))
          ..addRRect(shape),
      )
      ..drawRRect(
        shape.shift(offset),
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(GlassShadowPainter old) =>
      old.radius != radius ||
      old.color != color ||
      old.blur != blur ||
      old.offset != offset;
}
