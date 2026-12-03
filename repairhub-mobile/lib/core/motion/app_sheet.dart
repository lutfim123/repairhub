import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_motion.dart';
import 'pressable.dart';

/// "Laci" primitive: opens a Material 3 ModalBottomSheet with exact RepairHub
/// enter/exit curves (220 ms / 160 ms), `ink` 40% scrim, SafeArea, and keyboard
/// inset awareness (`viewInsets.bottom`).
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  Widget? titleTrailing,
  bool isScrollControlled = true,
}) {
  final motion = AppMotion.of(context);

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.ink.withValues(alpha: 0.40),
    elevation: 0,
    sheetAnimationStyle: motion.sheetAnimationStyle,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.card),
      ),
      side: BorderSide(color: AppColors.hairline, width: 1),
    ),
    builder: (BuildContext sheetContext) {
      final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
      final sheetMotion = AppMotion.of(sheetContext);

      return AnimatedPadding(
        duration: sheetMotion.stateChange,
        curve: sheetMotion.stateChangeCurve,
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.9,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.hairline,
                        borderRadius: AppRadius.fullAll,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                title,
                                style: AppTypography.title(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (titleTrailing != null) ...[
                              const SizedBox(width: AppSpacing.sm),
                              titleTrailing,
                            ],
                          ],
                        ),
                      ),
                      AppPressable(
                        minWidth: 48,
                        minHeight: 48,
                        borderRadius: AppRadius.fullAll,
                        pressedBackgroundColor: AppColors.paper,
                        onTap: () => Navigator.of(sheetContext).pop(),
                        child: const Center(
                          child: Icon(
                            Icons.close_rounded,
                            size: 24,
                            color: AppColors.mutedInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.base),
                  builder(sheetContext),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
