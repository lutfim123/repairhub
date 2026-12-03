import 'package:flutter/material.dart';

import '../motion/app_haptics.dart';
import '../motion/app_motion.dart';
import '../motion/pressable.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Material 3 styled segmented toggle (`Masuk | Daftar`, `Layanan | Kategori`).
class AppSegmentedBar extends StatelessWidget {
  const AppSegmentedBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.buttonAll,
        border: Border.all(color: AppColors.hairline, width: 1),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final bool selected = index == selectedIndex;
          return Expanded(
            child: AppPressable(
              minHeight: 48,
              minWidth: 48,
              borderRadius: AppRadius.mdAll,
              onTap: () {
                if (selected) return;
                AppHaptics.selectionClick();
                onChanged(index);
              },
              child: AnimatedContainer(
                duration: motion.stateChange,
                curve: motion.stateChangeCurve,
                constraints: const BoxConstraints(minHeight: 48),
                decoration: BoxDecoration(
                  color: selected ? AppColors.tintTeal : AppColors.surface,
                  borderRadius: AppRadius.mdAll,
                ),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Text(
                  labels[index],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: selected
                      ? AppTypography.bodySemibold(color: AppColors.primary)
                      : AppTypography.bodyMedium(color: AppColors.mutedInk),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
