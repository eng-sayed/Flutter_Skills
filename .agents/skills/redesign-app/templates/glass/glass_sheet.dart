import 'package:flutter/material.dart';

import '../../../config/res/config_imports.dart';
import 'liquid_glass.dart';

/// Surface of bottom sheets and dialogs: a thick, mostly opaque glass that
/// floats clear of the screen edges.
class GlassSheet extends StatelessWidget {
  const GlassSheet({
    super.key,
    required this.child,
    this.hasGrabber = false,
    this.radius,
  });

  final Widget child;
  final bool hasGrabber;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      radius: radius ?? AppCircular.r36,
      tint: AppColors.glassSheet,
      blur: 18,
      child: Material(
        type: MaterialType.transparency,
        child: hasGrabber
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _Grabber(),
                  Flexible(child: child),
                ],
              )
            : child,
      ),
    );
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSize.sW40,
      height: 5,
      margin: EdgeInsets.only(top: AppMargin.mH8),
      decoration: ShapeDecoration(
        color: AppColors.shade5,
        shape: const StadiumBorder(),
      ),
    );
  }
}
