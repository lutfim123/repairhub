import 'package:flutter/material.dart';

import '../../state/repairhub_store.dart';
import '../motion/pressable.dart';
import '../motion/slip_visibility.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Displays an inline Tidy Counter warning banner whenever a network/offline
/// error occurs (`store.networkError != null`), with a >=48px retry button.
class OfflineConnectionBanner extends StatelessWidget {
  const OfflineConnectionBanner({
    super.key,
    required this.store,
    this.padding = const EdgeInsets.only(bottom: AppSpacing.base),
  });

  final RepairHubStore store;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final error = store.networkError;

    return SlipVisibility(
      visible: error != null,
      maintainState: false,
      child: Padding(
        padding: padding,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.statusPembayaranBg,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: AppColors.statusPembayaranText, width: 1),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 22,
                color: AppColors.statusPembayaranText,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tidak ada koneksi',
                      style: AppTypography.bodySemibold(
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      error ?? '',
                      style: AppTypography.caption(color: AppColors.ink),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppPressable(
                minWidth: 48,
                minHeight: 48,
                borderRadius: AppRadius.buttonAll,
                backgroundColor: AppColors.surface,
                pressedBackgroundColor: AppColors.paper,
                border: Border.all(color: AppColors.hairline),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                onTap: store.isRefreshing ? null : () => store.refreshAll(),
                child: Center(
                  child: Text(
                    store.isRefreshing ? '...' : 'Coba lagi',
                    style: AppTypography.bodySemibold(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
