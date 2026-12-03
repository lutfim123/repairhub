import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_motion.dart';
import 'pressable.dart';
import 'swap_switcher.dart';

/// Confirmation dialog: radius 20, zero elevation, fade + scale 0.96 -> 1.0 in 120 ms.
Future<bool> showAppConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Kembali',
  bool destructive = true,
  Future<void> Function()? onConfirm,
}) async {
  final motion = AppMotion.of(context);

  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: cancelLabel,
    barrierColor: AppColors.ink.withValues(alpha: 0.40),
    transitionDuration: motion.stateChange,
    pageBuilder: (BuildContext dialogContext, Animation<double> a1,
        Animation<double> a2) {
      return _AppConfirmDialogBody(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        destructive: destructive,
        onConfirm: onConfirm,
      );
    },
    transitionBuilder: (BuildContext ctx, Animation<double> animation,
        Animation<double> secondary, Widget child) {
      final currentMotion = AppMotion.of(ctx);
      if (currentMotion.reducedMotion) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: currentMotion.stateChangeCurve,
        reverseCurve: currentMotion.stateChangeCurve,
      );
      final scale = Tween<double>(
        begin: AppMotion.dialogStartScale,
        end: 1.0,
      ).animate(curved);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: scale,
          child: child,
        ),
      );
    },
  );

  return result ?? false;
}

class _AppConfirmDialogBody extends StatefulWidget {
  const _AppConfirmDialogBody({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.destructive,
    this.onConfirm,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool destructive;
  final Future<void> Function()? onConfirm;

  @override
  State<_AppConfirmDialogBody> createState() => _AppConfirmDialogBodyState();
}

class _AppConfirmDialogBodyState extends State<_AppConfirmDialogBody> {
  bool _submitting = false;

  Future<void> _handleConfirm() async {
    if (_submitting) return;
    if (widget.onConfirm == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _submitting = true);
    try {
      await widget.onConfirm!();
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color confirmBg = widget.destructive
        ? AppColors.statusDitolakBg
        : AppColors.primary;
    final Color confirmFg = widget.destructive
        ? AppColors.statusDitolakText
        : AppColors.onPrimary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Material(
          color: AppColors.surface,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.cardAll,
            side: const BorderSide(color: AppColors.hairline, width: 1),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.base),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(widget.title, style: AppTypography.title()),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    widget.message,
                    style: AppTypography.body(color: AppColors.mutedInk),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  Row(
                    children: [
                      Expanded(
                        child: AppPressable(
                          minHeight: 48,
                          borderRadius: AppRadius.buttonAll,
                          backgroundColor: AppColors.surface,
                          pressedBackgroundColor: AppColors.paper,
                          border: Border.all(color: AppColors.hairline),
                          enabled: !_submitting,
                          onTap: () => Navigator.of(context).pop(false),
                          child: Center(
                            child: Text(
                              widget.cancelLabel,
                              style: AppTypography.bodySemibold(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppPressable(
                          minHeight: 48,
                          borderRadius: AppRadius.buttonAll,
                          backgroundColor: confirmBg,
                          pressedBackgroundColor: confirmBg,
                          enabled: !_submitting,
                          onTap: _handleConfirm,
                          child: Center(
                            child: SwapSwitcher(
                              child: _submitting
                                  ? SizedBox(
                                      key: const ValueKey<String>('loading'),
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: confirmFg,
                                      ),
                                    )
                                  : Text(
                                      widget.confirmLabel,
                                      key: ValueKey<String>(widget.confirmLabel),
                                      style: AppTypography.bodySemibold(
                                        color: confirmFg,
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
            ),
          ),
        ),
      ),
    );
  }
}
