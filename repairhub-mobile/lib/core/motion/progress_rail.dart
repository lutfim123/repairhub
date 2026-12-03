import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_motion.dart';

/// 5-step horizontal ProgressRail (`Diajukan`, `Diterima`, `Diperbaiki`,
/// `Pembayaran`, `Selesai`).
///
/// - Initial build renders directly in final state (no entrance animation).
/// - When [currentStep] increases while mounted, only the newly reached segment
///   fills left-to-right over `stateChange` (120 ms).
class ProgressRail extends StatefulWidget {
  const ProgressRail({
    super.key,
    required this.currentStep,
    this.showStepLabels = false,
  });

  /// Step 1..5 (`0` hides active highlight).
  final int currentStep;
  final bool showStepLabels;

  static const List<String> stepNames = <String>[
    'Diajukan',
    'Diterima',
    'Diperbaiki',
    'Pembayaran',
    'Selesai',
  ];

  @override
  State<ProgressRail> createState() => _ProgressRailState();
}

class _ProgressRailState extends State<ProgressRail>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late int _previousStep;

  @override
  void initState() {
    super.initState();
    _previousStep = widget.currentStep;
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.stateChangeDuration,
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = AppMotion.of(context).stateChange;
  }

  @override
  void didUpdateWidget(covariant ProgressRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentStep != widget.currentStep) {
      _previousStep = oldWidget.currentStep;
      final duration = AppMotion.of(context).stateChange;
      _controller.duration = duration;
      if (duration == Duration.zero) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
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
    final motion = AppMotion.of(context);

    return RepaintBoundary(
      child: Semantics(
        label: 'Progres servis tahap ${widget.currentStep} dari 5',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: List.generate(5, (index) {
                final int stepNumber = index + 1;
                final bool isLast = index == 4;
                final bool isNewlyActivated = stepNumber > _previousStep &&
                    stepNumber <= widget.currentStep;
                final bool isSettledToDone = stepNumber == _previousStep &&
                    widget.currentStep > _previousStep;

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: isLast ? 0 : AppSpacing.xs),
                    child: _RailSegment(
                      key: ValueKey<String>('rail_segment_$stepNumber'),
                      stepNumber: stepNumber,
                      currentStep: widget.currentStep,
                      isNewlyActivated: isNewlyActivated,
                      isSettledToDone: isSettledToDone,
                      controller: _controller,
                      curve: motion.stateChangeCurve,
                    ),
                  ),
                );
              }),
            ),
            if (widget.showStepLabels) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: List.generate(5, (index) {
                  final int stepNumber = index + 1;
                  final bool isCurrent = stepNumber == widget.currentStep;
                  return Expanded(
                    child: Text(
                      ProgressRail.stepNames[index],
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(
                        color: isCurrent
                            ? AppColors.primary
                            : AppColors.mutedInk,
                      ).copyWith(
                        fontSize: 11,
                        fontWeight:
                            isCurrent ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  );
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RailSegment extends StatelessWidget {
  const _RailSegment({
    super.key,
    required this.stepNumber,
    required this.currentStep,
    required this.isNewlyActivated,
    required this.isSettledToDone,
    required this.controller,
    required this.curve,
  });

  final int stepNumber;
  final int currentStep;
  final bool isNewlyActivated;
  final bool isSettledToDone;
  final AnimationController controller;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final bool isDone = stepNumber < currentStep;
    final bool isCurrent = stepNumber == currentStep;

    // Static segments do not listen to the animation controller.
    if (!isNewlyActivated && !isSettledToDone) {
      return _buildSegmentVisual(
        fillColor: isCurrent
            ? AppColors.accent
            : (isDone ? AppColors.primary : AppColors.hairline),
        fillFraction: 1.0,
        showDot: isCurrent,
      );
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, Widget? child) {
        final double t = curve.transform(controller.value);
        if (isSettledToDone) {
          final Color color =
              Color.lerp(AppColors.accent, AppColors.primary, t) ??
                  AppColors.primary;
          return _buildSegmentVisual(
            fillColor: color,
            fillFraction: 1.0,
            showDot: false,
          );
        }

        final Color targetColor =
            isCurrent ? AppColors.accent : AppColors.primary;
        return _buildSegmentVisual(
          fillColor: targetColor,
          fillFraction: t,
          showDot: isCurrent && t > 0.7,
        );
      },
    );
  }

  Widget _buildSegmentVisual({
    required Color fillColor,
    required double fillFraction,
    required bool showDot,
  }) {
    if (fillFraction >= 1.0) {
      return Container(
        height: 8,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: AppRadius.fullAll,
        ),
        alignment: Alignment.center,
        child: showDot
            ? Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppColors.ink,
                  shape: BoxShape.circle,
                ),
              )
            : null,
      );
    }

    return Container(
      height: 8,
      decoration: BoxDecoration(
        color: AppColors.hairline,
        borderRadius: AppRadius.fullAll,
      ),
      clipBehavior: Clip.antiAlias,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          key: ValueKey<String>('progress_segment_${stepNumber}_fill'),
          widthFactor: fillFraction.clamp(0.0, 1.0),
          child: Container(
            height: 8,
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: AppRadius.fullAll,
            ),
            alignment: Alignment.center,
            child: showDot
                ? Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.ink,
                      shape: BoxShape.circle,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
