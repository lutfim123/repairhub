import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class CustomerAvatar extends StatelessWidget {
  const CustomerAvatar({
    super.key,
    required this.initials,
    this.avatarUrl,
    this.size = 36,
    this.useAccent = false,
  });

  final String initials;
  final String? avatarUrl;
  final double size;
  final bool useAccent;

  @override
  Widget build(BuildContext context) {
    final Color bg = useAccent ? AppColors.accent : AppColors.tintTeal;
    final Color fg = useAccent ? AppColors.onAccent : AppColors.primary;
    final TextStyle style = size >= 64
        ? AppTypography.display(color: fg)
        : (size >= 44
            ? AppTypography.title(color: fg)
            : AppTypography.label(color: fg));

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: (avatarUrl != null && avatarUrl!.isNotEmpty)
          ? Image.network(
              avatarUrl!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => Text(initials, style: style),
            )
          : Text(initials, style: style),
    );
  }
}
