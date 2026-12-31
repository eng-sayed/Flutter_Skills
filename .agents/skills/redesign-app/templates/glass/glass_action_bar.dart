import 'package:flutter/material.dart';

import '../../../config/res/config_imports.dart';
import 'glass_edge.dart';
import 'liquid_glass.dart';

/// Floating glass tray at the bottom of a screen that holds its main action.
class GlassActionBar extends StatelessWidget {
  const GlassActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final double safe = MediaQuery.viewPaddingOf(context).bottom;
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            builder: (_, box) => GlassEdge.bottom(height: box.maxHeight),
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(
            top: AppPadding.pH16,
            start: AppPadding.pW16,
            end: AppPadding.pW16,
            bottom: safe > 0 ? safe * 0.6 : AppPadding.pH16,
          ),
          child: LiquidGlass(
            radius: AppCircular.r30,
            child: Padding(
              padding: EdgeInsets.all(AppPadding.pW8),
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}
