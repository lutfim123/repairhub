import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class CategoryIconTile extends StatelessWidget {
  const CategoryIconTile({
    super.key,
    required this.icon,
    this.size = 48,
    this.iconSize = 24,
    this.active = true,
    this.showBorder = true,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final bool active;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: active ? AppColors.tintTeal : AppColors.surface,
        borderRadius: AppRadius.buttonAll,
        border: showBorder
            ? Border.all(color: AppColors.hairline, width: 1)
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: iconSize,
        color: active ? AppColors.primary : AppColors.mutedInk,
      ),
    );
  }
}
