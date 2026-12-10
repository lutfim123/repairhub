import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Renders an uploaded device damage photo or service thumbnail cleanly via
/// `Image.memory` (picked camera/gallery file), `Image.network` (API storage URL),
/// or realistic device sample frames offline.
class DevicePhotoBox extends StatelessWidget {
  const DevicePhotoBox({
    super.key,
    required this.presetId,
    this.imageUrl,
    this.imageBytes,
    this.size = 80,
    this.showZoomBadge = false,
    this.fit = BoxFit.cover,
  });

  final String presetId;
  final String? imageUrl;
  final Uint8List? imageBytes;
  final double? size;
  final bool showZoomBadge;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final Widget visual;
    if (imageBytes != null && imageBytes!.isNotEmpty) {
      visual = Image.memory(
        imageBytes!,
        fit: fit,
        errorBuilder: (context, error, stack) => _SamplePhotoSurface(
          presetId: presetId,
        ),
      );
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      visual = Image.network(
        imageUrl!,
        fit: fit,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(color: AppColors.hairline);
        },
        errorBuilder: (context, error, stack) => _SamplePhotoSurface(
          presetId: presetId,
        ),
      );
    } else {
      visual = _SamplePhotoSurface(presetId: presetId);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: AppRadius.buttonAll,
        border: Border.all(color: AppColors.hairline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          visual,
          if (showZoomBadge)
            Positioned(
              right: AppSpacing.xs,
              bottom: AppSpacing.xs,
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: AppColors.ink,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.zoom_in_rounded,
                  size: 14,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SamplePhotoSurface extends StatelessWidget {
  const _SamplePhotoSurface({required this.presetId});

  final String presetId;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String tag, Color tint) = switch (presetId) {
      'laptop_thermal' || 'laptop_keyboard' => (
          Icons.laptop_mac_rounded,
          'UNIT-LAPTOP',
          AppColors.tintTeal,
        ),
      'tv_psu' => (
          Icons.tv_rounded,
          'UNIT-TV',
          AppColors.statusDiterimaBg,
        ),
      'ac_unit' => (
          Icons.ac_unit_rounded,
          'UNIT-AC',
          AppColors.tintTeal,
        ),
      'battery_swollen' => (
          Icons.battery_alert_rounded,
          'BATERAI',
          AppColors.statusMenungguBg,
        ),
      _ => (
          Icons.smartphone_rounded,
          'FOTO-UNIT',
          AppColors.tintTeal,
        ),
    };

    return Container(
      color: tint,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _PhotoCrackOverlayPainter()),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 28, color: AppColors.primary),
                const SizedBox(height: 2),
                Text(
                  tag,
                  style: AppTypography.monoSm(color: AppColors.ink)
                      .copyWith(fontSize: 9),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoCrackOverlayPainter extends CustomPainter {
  const _PhotoCrackOverlayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.ink.withValues(alpha: 0.14)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(size.width * 0.72, size.height * 0.14)
      ..lineTo(size.width * 0.56, size.height * 0.34)
      ..lineTo(size.width * 0.65, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.80);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
