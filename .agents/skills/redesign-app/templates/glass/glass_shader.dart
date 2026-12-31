import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// The compiled refraction shader of [LiquidGlass], loaded once on first use.
///
/// Only Impeller can run a shader over the content behind a widget. Until the
/// shader is ready, and on any other renderer, [program] stays null and the
/// glass is drawn frosted without the bent edge.
abstract final class GlassShader {
  static const String _asset = 'shaders/liquid_glass.frag';

  static final ValueNotifier<ui.FragmentProgram?> program =
      ValueNotifier<ui.FragmentProgram?>(null);

  static bool _requested = false;

  static Future<void> ensureLoaded() async {
    if (_requested || !ui.ImageFilter.isShaderFilterSupported) return;
    _requested = true;
    try {
      program.value = await ui.FragmentProgram.fromAsset(_asset);
    } catch (e) {
      // The frosted look needs no shader, so a failed load is not an error.
      if (kDebugMode) debugPrint('GlassShader: $e');
    }
  }
}
