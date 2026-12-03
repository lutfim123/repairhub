import 'package:flutter/material.dart';

/// Single source of truth for RepairHub motion durations and curves.
///
/// Outside `lib/core/motion/`, literal `Duration(milliseconds: ...)` and
/// `Curves.*` are prohibited so every transition remains crisp, mechanical,
/// and reduced-motion aware.
abstract final class AppMotion {
  static const Duration pressDuration = Duration(milliseconds: 80);
  static const Duration stateChangeDuration = Duration(milliseconds: 120);
  static const Duration expandDuration = Duration(milliseconds: 160);
  static const Duration sheetEnterDuration = Duration(milliseconds: 220);
  static const Duration sheetExitDuration = Duration(milliseconds: 160);

  static const Curve pressCurve = Curves.easeOut;
  static const Curve stateChangeCurve = Curves.easeOut;
  static const Curve expandCurve = Curves.easeOut;
  static const Curve sheetEnterCurve = Cubic(0.2, 0, 0, 1);
  static const Curve sheetExitCurve = Cubic(0.4, 0, 1, 1);

  static const double pressScale = 0.99;
  static const double stampStartScale = 1.04;
  static const double dialogStartScale = 0.96;
  static const double rupiahShiftPx = 6.0;

  static MotionSpec of(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      return const MotionSpec.reduced();
    }
    return const MotionSpec.standard();
  }
}

/// Resolved motion tokens for the current [MediaQuery.disableAnimationsOf] setting.
@immutable
class MotionSpec {
  const MotionSpec.standard()
      : reducedMotion = false,
        press = AppMotion.pressDuration,
        stateChange = AppMotion.stateChangeDuration,
        expand = AppMotion.expandDuration,
        sheetEnter = AppMotion.sheetEnterDuration,
        sheetExit = AppMotion.sheetExitDuration,
        pressCurve = AppMotion.pressCurve,
        stateChangeCurve = AppMotion.stateChangeCurve,
        expandCurve = AppMotion.expandCurve,
        sheetEnterCurve = AppMotion.sheetEnterCurve,
        sheetExitCurve = AppMotion.sheetExitCurve;

  const MotionSpec.reduced()
      : reducedMotion = true,
        press = Duration.zero,
        stateChange = Duration.zero,
        expand = Duration.zero,
        sheetEnter = Duration.zero,
        sheetExit = Duration.zero,
        pressCurve = Curves.linear,
        stateChangeCurve = Curves.linear,
        expandCurve = Curves.linear,
        sheetEnterCurve = Curves.linear,
        sheetExitCurve = Curves.linear;

  final bool reducedMotion;
  final Duration press;
  final Duration stateChange;
  final Duration expand;
  final Duration sheetEnter;
  final Duration sheetExit;
  final Curve pressCurve;
  final Curve stateChangeCurve;
  final Curve expandCurve;
  final Curve sheetEnterCurve;
  final Curve sheetExitCurve;

  AnimationStyle get sheetAnimationStyle => AnimationStyle(
        duration: sheetEnter,
        curve: sheetEnterCurve,
        reverseDuration: sheetExit,
        reverseCurve: sheetExitCurve,
      );
}
