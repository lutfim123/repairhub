import 'package:flutter/material.dart';

import '../../models/transaction_model.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_motion.dart';

/// "Stempel" primitive for repair status pills.
///
/// Colors transition in 120 ms (`stateChange`), while a changed status label
/// enters from scale 1.04 -> 1.0 and opacity 0 -> 1 without overshoot.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.status,
    this.compact = false,
    this.heroTag,
  });

  final RepairStatus status;
  final bool compact;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);

    final Widget pill = Semantics(
      liveRegion: true,
      label: 'Status servis: ${status.label}',
      child: RepaintBoundary(
        child: AnimatedContainer(
          duration: motion.stateChange,
          curve: motion.stateChangeCurve,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppSpacing.sm : AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: status.backgroundColor,
            borderRadius: AppRadius.fullAll,
          ),
          child: AnimatedSwitcher(
            duration: motion.stateChange,
            switchInCurve: motion.stateChangeCurve,
            switchOutCurve: motion.stateChangeCurve,
            transitionBuilder: (Widget child, Animation<double> animation) {
              if (motion.reducedMotion) return child;
              final bool isIncoming = child.key == ValueKey<RepairStatus>(status);
              if (!isIncoming) {
                return FadeTransition(opacity: animation, child: child);
              }
              final Animation<double> stampScale = Tween<double>(
                begin: AppMotion.stampStartScale,
                end: 1.0,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: stampScale,
                  child: child,
                ),
              );
            },
            child: Text(
              status.label.toUpperCase(),
              key: ValueKey<RepairStatus>(status),
              style: AppTypography.label(color: status.textColor),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );

    if (heroTag == null) return pill;
    return Hero(
      tag: heroTag!,
      child: Material(
        type: MaterialType.transparency,
        child: pill,
      ),
    );
  }
}
