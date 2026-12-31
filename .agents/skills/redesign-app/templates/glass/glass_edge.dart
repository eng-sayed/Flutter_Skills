import 'package:flutter/material.dart';

import '../../../config/res/config_imports.dart';

/// Fades the content out towards a screen edge, under the floating controls,
/// so a title stays readable whatever scrolls beneath it.
class GlassEdge extends StatelessWidget {
  const GlassEdge.top({super.key, required this.height}) : _isTop = true;
  const GlassEdge.bottom({super.key, required this.height}) : _isTop = false;

  final double height;
  final bool _isTop;

  @override
  Widget build(BuildContext context) {
    final Color page = AppColors.scaffoldBackground;
    return IgnorePointer(
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: _isTop ? Alignment.topCenter : Alignment.bottomCenter,
            end: _isTop ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [
              page.withValues(alpha: 0.94),
              page.withValues(alpha: 0.7),
              page.withValues(alpha: 0),
            ],
            stops: const [0, 0.55, 1],
          ),
        ),
      ),
    );
  }
}

/// Keeps the status bar readable over pages that scroll under it and have no
/// floating header of their own.
class GlassStatusEdge extends StatelessWidget {
  const GlassStatusEdge({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        PositionedDirectional(
          top: 0,
          start: 0,
          end: 0,
          child: GlassEdge.top(
            height: MediaQuery.viewPaddingOf(context).top + AppPadding.pH12,
          ),
        ),
      ],
    );
  }
}

/// Room the floating bars take from the page. The page scrolls under them, so
/// its scroll views add these to their own padding.
extension GlassInsets on BuildContext {
  double get topInset => MediaQuery.paddingOf(this).top;
  double get bottomInset => MediaQuery.paddingOf(this).bottom;
}
