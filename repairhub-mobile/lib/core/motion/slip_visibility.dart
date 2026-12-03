import 'package:flutter/material.dart';

import 'app_motion.dart';

/// "Selip" primitive: expands/collapses height (`expand` 160 ms) accompanied by
/// fade (`stateChange` 120 ms), like moving a paper slip onto or off a stack.
class SlipVisibility extends StatefulWidget {
  const SlipVisibility({
    super.key,
    required this.visible,
    required this.child,
    this.axisAlignment = -1.0,
    this.maintainState = true,
  });

  final bool visible;
  final Widget child;
  final double axisAlignment;
  final bool maintainState;

  @override
  State<SlipVisibility> createState() => _SlipVisibilityState();
}

class _SlipVisibilityState extends State<SlipVisibility>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _sizeAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.expandDuration,
      value: widget.visible ? 1.0 : 0.0,
    );
    _rebuildAnimations(AppMotion.expandCurve, AppMotion.stateChangeCurve);
  }

  void _rebuildAnimations(Curve sizeCurve, Curve fadeCurve) {
    _sizeAnimation = CurvedAnimation(
      parent: _controller,
      curve: sizeCurve,
      reverseCurve: sizeCurve,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Interval(0.0, 0.75, curve: fadeCurve),
      reverseCurve: Interval(0.25, 1.0, curve: fadeCurve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = AppMotion.of(context);
    _controller.duration = motion.expand;
    _rebuildAnimations(motion.expandCurve, motion.stateChangeCurve);
  }

  @override
  void didUpdateWidget(covariant SlipVisibility oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visible != widget.visible) {
      final motion = AppMotion.of(context);
      _controller.duration = motion.expand;
      if (motion.reducedMotion) {
        _controller.value = widget.visible ? 1.0 : 0.0;
      } else if (widget.visible) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        if (_controller.isDismissed && !widget.visible) {
          if (!widget.maintainState) {
            return const SizedBox.shrink();
          }
          return Visibility(
            visible: false,
            maintainState: true,
            child: child!,
          );
        }

        return ClipRect(
          child: SizeTransition(
            sizeFactor: _sizeAnimation,
            alignment: Alignment(0.0, widget.axisAlignment),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Builds a "Selip" exit/insert animation for `AnimatedList` items.
Widget buildSlipListTransition({
  required Animation<double> animation,
  required Widget child,
  required MotionSpec motion,
}) {
  if (motion.reducedMotion) return child;
  final sizeCurve = CurvedAnimation(
    parent: animation,
    curve: motion.expandCurve,
    reverseCurve: motion.expandCurve,
  );
  final fadeCurve = CurvedAnimation(
    parent: animation,
    curve: Interval(0.0, 0.75, curve: motion.stateChangeCurve),
    reverseCurve: Interval(0.25, 1.0, curve: motion.stateChangeCurve),
  );
  return SizeTransition(
    sizeFactor: sizeCurve,
    alignment: Alignment.topCenter,
    child: FadeTransition(
      opacity: fadeCurve,
      child: child,
    ),
  );
}
