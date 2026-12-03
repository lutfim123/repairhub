import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/repairhub_wordmark.dart';

/// Static splash screen on `#F6F4EE` paper with the RepairHub wordmark.
/// No animated logo and no artificial delay.
class AppSplashScreen extends StatelessWidget {
  const AppSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const RepairHubWordmark(),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Servis elektronik, progresnya kelihatan.',
                style: AppTypography.body(color: AppColors.mutedInk),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
