import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Handoff §2.8 motion tokens: Smart Animate on cubic-bezier(0.22, 1, 0.36, 1)
/// (`motion/easing/soft`), fast 200 / base 300 / smooth 450 ms (screens);
/// rings use 600 ms on first appearance ([slow]). Every duration collapses to zero when
/// the OS asks for reduced motion.
abstract final class AppMotion {
  static const Curve curve = Cubic(0.22, 1, 0.36, 1);
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration base = Duration(milliseconds: 300);

  /// `motion/duration/smooth` — screen transitions.
  static const Duration smooth = Duration(milliseconds: 450);

  /// Ring first-appearance duration (handoff §2.8, not a JSON token).
  static const Duration slow = Duration(milliseconds: 600);

  /// Delay between consecutive items of a staggered entrance.
  static const Duration stagger = Duration(milliseconds: 60);

  /// Stagger stops growing after this many items so long lists don't lag.
  static const int maxStaggerItems = 8;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;

  static AnimationStyle sheet(BuildContext context) => AnimationStyle(
    curve: curve,
    reverseCurve: curve,
    duration: of(context, base),
    reverseDuration: of(context, fast),
  );

  /// Light tick for selections (tabs, pills, toggles, OTP digit complete).
  static void selectionTick() => HapticFeedback.selectionClick();

  /// Slightly heavier tick for primary confirmations (join, save, add).
  static void confirmTick() => HapticFeedback.lightImpact();
}
