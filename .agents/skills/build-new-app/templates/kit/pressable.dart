import 'package:material_ui/material_ui.dart';

import 'app_motion.dart';

/// Tap target that shrinks to [scale] while pressed and springs back on
/// release (cards, rows, chips, icon buttons). Use instead of a bare
/// GestureDetector so every tappable surface responds the same way.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.scale = 0.97,
    this.haptic = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  /// Fire a selection tick on tap (pills, tabs, toggles).
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  final ValueNotifier<bool> _pressed = ValueNotifier<bool>(false);

  bool get _enabled => widget.onTap != null;

  @override
  void dispose() {
    _pressed.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.haptic) AppMotion.selectionTick();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Without an action nothing is registered, so a tappable parent still
      // gets the tap.
      behavior: _enabled
          ? HitTestBehavior.opaque
          : HitTestBehavior.deferToChild,
      onTapDown: _enabled ? (_) => _pressed.value = true : null,
      onTapUp: _enabled ? (_) => _pressed.value = false : null,
      onTapCancel: _enabled ? () => _pressed.value = false : null,
      onTap: _enabled ? _handleTap : null,
      child: ValueListenableBuilder<bool>(
        valueListenable: _pressed,
        child: widget.child,
        builder: (context, pressed, child) => AnimatedScale(
          scale: pressed ? widget.scale : 1,
          duration: AppMotion.of(context, AppMotion.fast),
          curve: AppMotion.curve,
          child: child,
        ),
      ),
    );
  }
}
