import 'package:flutter/material.dart';

import '../../../config/res/config_imports.dart';
import '../../shared/extensions/text_style_extensions.dart';
import 'glass_card.dart';

/// Equal-width choices in one capsule; a brand pill slides under the chosen
/// one.
class GlassSegments extends StatelessWidget {
  const GlassSegments({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.keyOf,
    this.height,
    this.fontSize,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// Test key of each choice.
  final Key Function(int index)? keyOf;
  final double? height;
  final double? fontSize;

  static const double _capsule = 999;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height ?? AppSize.sH48,
      padding: EdgeInsets.all(AppPadding.pW4),
      decoration: GlassCard.decoration(radius: _capsule),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional(
              labels.length < 2
                  ? 0
                  : selectedIndex / (labels.length - 1) * 2 - 1,
              0,
            ),
            child: FractionallySizedBox(
              widthFactor: 1 / labels.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  gradient: AppColors.gradient,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (int index, String label) in labels.indexed)
                Expanded(
                  child: GestureDetector(
                    key: keyOf?.call(index),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(index),
                    child: Center(
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.15,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: const TextStyle().s13.bold
                                .copyWith(fontSize: fontSize)
                                .setColor(
                                  index == selectedIndex
                                      ? AppColors.white
                                      : AppColors.textCaption,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
