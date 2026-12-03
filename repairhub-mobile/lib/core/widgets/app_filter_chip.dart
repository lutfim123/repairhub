import 'package:flutter/material.dart';

import '../motion/app_haptics.dart';
import '../motion/app_motion.dart';
import '../motion/pressable.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Fully rounded filter chip with 120 ms color transition and `selectionClick` haptic.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.unselectedColor = AppColors.surface,
    this.uppercase = true,
    this.minHeight = 48,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color unselectedColor;
  final bool uppercase;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final Color bg = selected ? AppColors.primary : unselectedColor;
    final Color fg = selected ? AppColors.onPrimary : AppColors.ink;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: AppPressable(
        minHeight: minHeight,
        minWidth: 48,
        borderRadius: AppRadius.fullAll,
        onTap: () {
          AppHaptics.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: motion.stateChange,
          curve: motion.stateChangeCurve,
          constraints: BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.base),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadius.fullAll,
            border: selected
                ? null
                : Border.all(color: AppColors.hairline, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 20,
                  color: selected ? AppColors.onPrimary : AppColors.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Text(
                uppercase ? label.toUpperCase() : label,
                style: uppercase
                    ? AppTypography.label(color: fg)
                    : AppTypography.bodyMedium(color: fg),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
