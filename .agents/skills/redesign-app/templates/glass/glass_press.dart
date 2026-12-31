import 'package:flutter/material.dart';

/// Swells its [child] while a finger is on it, the way glass controls answer a
/// touch. It only watches the pointer: taps still belong to the child.
class GlassPress extends StatefulWidget {
  const GlassPress({super.key, required this.child, this.scale = 1.06});

  final Widget child;
  final double scale;

  @override
  State<GlassPress> createState() => _GlassPressState();
}

class _GlassPressState extends State<GlassPress> {
  final ValueNotifier<bool> _pressed = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _pressed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _pressed.value = true,
      onPointerUp: (_) => _pressed.value = false,
      onPointerCancel: (_) => _pressed.value = false,
      child: ValueListenableBuilder<bool>(
        valueListenable: _pressed,
        builder: (_, pressed, child) => AnimatedScale(
          scale: pressed && !MediaQuery.disableAnimationsOf(context)
              ? widget.scale
              : 1,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutBack,
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
