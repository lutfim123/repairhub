import 'package:flutter/material.dart';

import '../motion/pressable.dart';
import '../motion/swap_switcher.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Filled teal primary button (52px high, radius 16, width-locked loading state).
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.backgroundColor = AppColors.primary,
    this.foregroundColor = AppColors.onPrimary,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !loading;

    final Widget content = SwapSwitcher(
      child: loading
          ? SizedBox(
              key: const ValueKey<String>('loading'),
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foregroundColor,
              ),
            )
          : Row(
              key: ValueKey<String>(label),
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: foregroundColor),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemibold(color: foregroundColor),
                  ),
                ),
              ],
            ),
    );

    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: AppPressable(
        minHeight: 52,
        minWidth: 48,
        enabled: enabled,
        onTap: enabled ? onPressed : null,
        backgroundColor: enabled
            ? backgroundColor
            : AppColors.mutedInk.withValues(alpha: 0.35),
        pressedBackgroundColor: AppColors.pressedPrimary,
        borderRadius: AppRadius.buttonAll,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Center(widthFactor: fullWidth ? null : 1.0, child: content),
      ),
    );
  }
}

/// Outlined secondary button (52px high, radius 16).
class AppOutlinedButton extends StatelessWidget {
  const AppOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.foregroundColor = AppColors.ink,
    this.borderColor = AppColors.hairline,
    this.backgroundColor = AppColors.surface,
    this.pressedBackgroundColor = AppColors.paper,
    this.fullWidth = true,
    this.minHeight = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final Color foregroundColor;
  final Color borderColor;
  final Color backgroundColor;
  final Color pressedBackgroundColor;
  final bool fullWidth;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !loading;

    final Widget content = SwapSwitcher(
      child: loading
          ? SizedBox(
              key: const ValueKey<String>('loading'),
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foregroundColor,
              ),
            )
          : Row(
              key: ValueKey<String>(label),
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: foregroundColor),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySemibold(color: foregroundColor),
                  ),
                ),
              ],
            ),
    );

    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: AppPressable(
        minHeight: minHeight,
        minWidth: 48,
        enabled: enabled,
        onTap: enabled ? onPressed : null,
        backgroundColor: backgroundColor,
        pressedBackgroundColor: pressedBackgroundColor,
        border: Border.all(color: borderColor, width: 1),
        borderRadius: AppRadius.buttonAll,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Center(widthFactor: fullWidth ? null : 1.0, child: content),
      ),
    );
  }
}

/// 48px+ square icon button with 16px corner radius and 1px hairline border.
class AppSquareIconButton extends StatelessWidget {
  const AppSquareIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.size = 48,
    this.backgroundColor = AppColors.surface,
    this.iconColor = AppColors.ink,
    this.showUnreadDot = false,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final double size;
  final Color backgroundColor;
  final Color iconColor;
  final bool showUnreadDot;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: AppPressable(
        minWidth: size,
        minHeight: size,
        onTap: onTap,
        backgroundColor: backgroundColor,
        pressedBackgroundColor: AppColors.paper,
        border: Border.all(color: AppColors.hairline, width: 1),
        borderRadius: AppRadius.buttonAll,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 24, color: iconColor),
              Positioned(
                top: 11,
                right: 11,
                child: SwapSwitcher(
                  child: showUnreadDot
                      ? Container(
                          key: const ValueKey<bool>(true),
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.statusPembayaranText,
                            shape: BoxShape.circle,
                          ),
                        )
                      : const SizedBox.shrink(key: ValueKey<bool>(false)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
