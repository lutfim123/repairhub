import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'app_motion.dart';
import 'pressable.dart';

/// "Sambung" primitive: translucent lightbox route with Hero photo and `ink` 80% scrim.
Future<void> showPhotoLightbox({
  required BuildContext context,
  required Object heroTag,
  required Widget imageChild,
  String caption = 'Foto kerusakan perangkat',
}) {
  final motion = AppMotion.of(context);

  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: AppColors.ink.withValues(alpha: 0.80),
      transitionDuration: motion.sheetEnter,
      reverseTransitionDuration: motion.sheetExit,
      pageBuilder: (BuildContext routeContext, Animation<double> a1,
          Animation<double> a2) {
        return _PhotoLightboxPage(
          heroTag: heroTag,
          imageChild: imageChild,
          caption: caption,
        );
      },
      transitionsBuilder: (BuildContext ctx, Animation<double> animation,
          Animation<double> secondary, Widget child) {
        if (AppMotion.of(ctx).reducedMotion) return child;
        return FadeTransition(opacity: animation, child: child);
      },
    ),
  );
}

class _PhotoLightboxPage extends StatelessWidget {
  const _PhotoLightboxPage({
    required this.heroTag,
    required this.imageChild,
    required this.caption,
  });

  final Object heroTag;
  final Widget imageChild;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).pop(),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 380),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.cardAll,
                    border: Border.all(color: AppColors.hairline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.base,
                          vertical: AppSpacing.xs,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                caption,
                                style: AppTypography.bodySemibold(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            AppPressable(
                              minWidth: 48,
                              minHeight: 48,
                              borderRadius: AppRadius.fullAll,
                              pressedBackgroundColor: AppColors.paper,
                              onTap: () => Navigator.of(context).pop(),
                              child: const Center(
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 24,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      AspectRatio(
                        aspectRatio: 4 / 3,
                        child: Hero(
                          tag: heroTag,
                          child: imageChild,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
