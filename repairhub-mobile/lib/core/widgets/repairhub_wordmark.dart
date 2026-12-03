import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

class RepairHubWordmark extends StatelessWidget {
  const RepairHubWordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.ink, width: 1),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          'RepairHub',
          style: AppTypography.title(color: AppColors.primary),
        ),
      ],
    );
  }
}

class LimeHighlightSpan extends StatelessWidget {
  const LimeHighlightSpan({
    super.key,
    required this.text,
    this.textStyle,
  });

  final String text;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: AppRadius.smAll,
      ),
      child: Text(
        text,
        style: textStyle ?? AppTypography.display(color: AppColors.onAccent),
      ),
    );
  }
}
