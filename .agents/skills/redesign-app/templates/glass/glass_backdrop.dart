import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'glass_shader.dart';

/// Paints [child] over a blurred, more saturated and — where the renderer can —
/// refracted copy of whatever lies behind it.
class GlassBackdrop extends StatefulWidget {
  const GlassBackdrop({
    super.key,
    required this.radius,
    required this.blur,
    required this.tint,
    required this.refraction,
    required this.child,
  });

  final double radius;
  final double blur;
  final Color tint;

  /// How far, in logical pixels, the rim bends the content behind it; 0 keeps
  /// the plain frosted look.
  final double refraction;
  final Widget child;

  @override
  State<GlassBackdrop> createState() => _GlassBackdropState();
}

class _GlassBackdropState extends State<GlassBackdrop> {
  @override
  void initState() {
    super.initState();
    if (widget.refraction > 0) GlassShader.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: ValueListenableBuilder<ui.FragmentProgram?>(
        valueListenable: GlassShader.program,
        builder: (context, program, _) => _GlassFilter(
          program: widget.refraction > 0 ? program : null,
          radius: widget.radius,
          blur: widget.blur,
          tint: widget.tint,
          refraction: widget.refraction,
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
          motion: ModalRoute.of(context)?.animation,
          child: widget.child,
        ),
      ),
    );
  }
}

class _GlassFilter extends SingleChildRenderObjectWidget {
  const _GlassFilter({
    required this.program,
    required this.radius,
    required this.blur,
    required this.tint,
    required this.refraction,
    required this.pixelRatio,
    required this.motion,
    required super.child,
  });

  final ui.FragmentProgram? program;
  final double radius;
  final double blur;
  final Color tint;
  final double refraction;
  final double pixelRatio;
  final Listenable? motion;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGlassFilter()..apply(this);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderGlassFilter renderObject,
  ) => renderObject.apply(this);
}

class _RenderGlassFilter extends RenderProxyBox {
  /// Width of the curved rim relative to how far it bends the light.
  static const double _bezelRatio = 1.1;
  static const double _saturation = 1.5;

  _GlassFilter? _spec;
  ui.FragmentShader? _shader;

  void apply(_GlassFilter spec) {
    final _GlassFilter? old = _spec;
    _spec = spec;
    if (old?.program != spec.program) {
      _shader?.dispose();
      _shader = spec.program?.fragmentShader();
    }
    if (attached && old?.motion != spec.motion) {
      old?.motion?.removeListener(markNeedsPaint);
      spec.motion?.addListener(markNeedsPaint);
    }
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    // The shader works in screen pixels: a page transition moves the glass
    // without repainting it, so it follows the route's animation.
    _spec?.motion?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _spec?.motion?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  bool get isRepaintBoundary => false;

  ui.ImageFilter _filter(_GlassFilter spec) {
    final ui.ImageFilter blur = ui.ImageFilter.blur(
      sigmaX: spec.blur,
      sigmaY: spec.blur,
      tileMode: TileMode.mirror,
    );
    final ui.FragmentShader? shader = _shader;
    if (shader == null) {
      return ui.ImageFilter.compose(
        outer: ColorFilter.matrix(_saturate(_saturation)),
        inner: blur,
      );
    }

    final double dpr = spec.pixelRatio;
    final Rect box = MatrixUtils.transformRect(
      getTransformTo(null),
      Offset.zero & size,
    );
    final double scale = size.width == 0 ? 1 : box.width / size.width;
    // Uniforms 0 and 1 are the backdrop size, set by the engine.
    final List<double> values = [
      box.left * dpr,
      box.top * dpr,
      box.width * dpr,
      box.height * dpr,
      spec.radius.clamp(0, size.shortestSide / 2) * scale * dpr,
      spec.refraction * _bezelRatio * scale * dpr,
      spec.refraction * scale * dpr,
      _saturation,
      spec.tint.r,
      spec.tint.g,
      spec.tint.b,
      spec.tint.a,
    ];
    for (final (int i, double value) in values.indexed) {
      shader.setFloat(i + 2, value);
    }
    return ui.ImageFilter.compose(
      outer: ui.ImageFilter.shader(shader),
      inner: blur,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final _GlassFilter? spec = _spec;
    if (child == null || spec == null) return;
    final BackdropFilterLayer glass =
        (layer as BackdropFilterLayer?) ?? BackdropFilterLayer();
    glass.filter = _filter(spec);
    layer = glass;
    context.pushLayer(glass, (inner, innerOffset) {
      if (_shader == null) {
        inner.canvas.drawRect(innerOffset & size, Paint()..color = spec.tint);
      }
      super.paint(inner, innerOffset);
    }, offset);
  }

  static List<double> _saturate(double s) {
    const double r = 0.2126, g = 0.7152, b = 0.0722;
    final double i = 1 - s;
    return [
      i * r + s, i * g, i * b, 0, 0, //
      i * r, i * g + s, i * b, 0, 0, //
      i * r, i * g, i * b + s, 0, 0, //
      0, 0, 0, 1, 0, //
    ];
  }
}
