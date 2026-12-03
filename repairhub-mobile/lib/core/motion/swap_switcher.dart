import 'package:flutter/material.dart';

import 'app_motion.dart';

/// "Tukar" primitive: cross-fades between keyed widgets over `stateChange` (120 ms).
///
/// Initial build does not animate; only state changes trigger the swap.
class SwapSwitcher extends StatelessWidget {
  const SwapSwitcher({
    super.key,
    required this.child,
    this.alignment = Alignment.center,
    this.duration,
  });

  final Widget child;
  final AlignmentGeometry alignment;
  final Duration? duration;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final effectiveDuration =
        motion.reducedMotion ? Duration.zero : (duration ?? motion.stateChange);

    return AnimatedSwitcher(
      duration: effectiveDuration,
      switchInCurve: motion.stateChangeCurve,
      switchOutCurve: motion.stateChangeCurve,
      layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
        return Stack(
          alignment: alignment,
          children: <Widget>[
            ...previousChildren,
            ...<Widget>[?currentChild],
          ],
        );
      },
      transitionBuilder: (Widget child, Animation<double> animation) {
        if (motion.reducedMotion) return child;
        return FadeTransition(opacity: animation, child: child);
      },
      child: child,
    );
  }
}
