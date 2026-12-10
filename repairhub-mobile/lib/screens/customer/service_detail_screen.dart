import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/motion/app_dialog.dart';
import '../../core/motion/photo_lightbox.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/progress_rail.dart';
import '../../core/motion/rupiah_text.dart';
import '../../core/motion/slip_visibility.dart';
import '../../core/motion/status_pill.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/photo_picker_helper.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/category_icon_tile.dart';
import '../../core/widgets/device_photo_box.dart';
import '../../core/widgets/ticket_stub_card.dart';
import '../../models/transaction_model.dart';
import '../../state/repairhub_store.dart';

class ServiceDetailScreen extends StatelessWidget {
  const ServiceDetailScreen({
    super.key,
    required this.store,
    required this.transactionId,
    this.heroTagPrefix = 'detail_',
  });

  final RepairHubStore store;
  final int transactionId;
  final String heroTagPrefix;

  Future<void> _confirmCancel(
    BuildContext context,
    RepairTransaction tx,
  ) async {
    String? cancelErr;
    await showAppConfirmDialog(
      context: context,
      title: 'Batalkan pengajuan?',
      message:
          'Pengajuan servis ${tx.transactionCode} akan dibatalkan dan masuk ke riwayat.',
      confirmLabel: 'Ya, batalkan',
      onConfirm: () async {
        cancelErr = await store.cancelTransactionByCustomer(tx.id);
      },
    );
    if (cancelErr != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cancelErr!),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _replacePhoto(BuildContext context, RepairTransaction tx) async {
    final presets = <String>[
      'phone_cracked',
      'battery_swollen',
      'laptop_thermal',
      'ac_unit',
    ];
    final currentIdx = presets.indexOf(tx.devicePhotoPreset);
    final nextPreset = presets[(currentIdx + 1) % presets.length];

    PickedPhotoData? picked;
    if (store.useApi) {
      try {
        picked = await PhotoPickerHelper.pickFromSource(ImageSource.gallery);
        if (picked == null) return;
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka galeri perangkat.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    final err = await store.replaceTransactionPhoto(
      tx.id,
      nextPreset,
      photoBytes: picked?.bytes,
      photoFilename: picked?.filename,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Foto perangkat berhasil diperbarui.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (BuildContext context, _) {
        final tx = store.transactionById(transactionId);
        if (tx == null) {
          return Scaffold(
            backgroundColor: AppColors.paper,
            body: SafeArea(
              child: Center(
                child: Text(
                  'Data servis tidak ditemukan.',
                  style: AppTypography.body(color: AppColors.mutedInk),
                ),
              ),
            ),
          );
        }

        final bool showRail = tx.status.progressStep > 0;
        final bool showFinalCost = tx.finalCost != null &&
            (tx.status == RepairStatus.waitingPayment ||
                tx.status == RepairStatus.completed);
        final String photoHeroTag = 'customer_photo_${tx.id}';

        return Scaffold(
          backgroundColor: AppColors.paper,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // AppBar: back arrow + mono ticket code
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.base,
                    AppSpacing.screen,
                    AppSpacing.base,
                  ),
                  child: Row(
                    children: [
                      AppSquareIconButton(
                        icon: Icons.arrow_back_rounded,
                        semanticLabel: 'Kembali',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Hero(
                          tag: '${heroTagPrefix}ticket_code_${tx.id}',
                          child: Material(
                            type: MaterialType.transparency,
                            child: Text(
                              tx.transactionCode,
                              style: AppTypography.monoTitle(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      0,
                      AppSpacing.screen,
                      AppSpacing.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Summary Card
                        RepairHubCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    tx.primaryCategoryName.toUpperCase(),
                                    style: AppTypography.label(
                                      color: AppColors.mutedInk,
                                    ),
                                  ),
                                  StatusPill(
                                    status: tx.status,
                                    compact: true,
                                    heroTag:
                                        '${heroTagPrefix}ticket_status_${tx.id}',
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.base),
                              Row(
                                children: [
                                  CategoryIconTile(
                                    icon: tx.primaryIconKey.iconData,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      tx.deviceFullName,
                                      style: AppTypography.title(),
                                    ),
                                  ),
                                ],
                              ),
                              if (showRail) ...[
                                const SizedBox(height: AppSpacing.base),
                                ProgressRail(
                                  currentStep: tx.status.progressStep,
                                  showStepLabels: true,
                                ),
                              ],
                              const SizedBox(height: AppSpacing.base),
                              const DashedHairlineDivider(),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Diajukan: ${AppDateFormatter.dateTime(tx.submittedAt)}',
                                style: AppTypography.monoSm(),
                              ),
                              if (tx.completedAt != null) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Selesai: ${AppDateFormatter.dateTime(tx.completedAt!)}',
                                  style: AppTypography.monoSm(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.base),

                        // Static red-tinted card for Ditolak (no shake, no technician name)
                        if (tx.status == RepairStatus.rejected &&
                            tx.rejectionReason != null) ...[
                          RepairHubCard(
                            backgroundColor: AppColors.statusDitolakBg,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ALASAN PENOLAKAN',
                                  style: AppTypography.label(
                                    color: AppColors.statusDitolakText,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  tx.rejectionReason!,
                                  style: AppTypography.body(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.base),
                        ],

                        // Catatan teknisi (note text only, no technician name)
                        if (tx.technicianNotes != null &&
                            tx.technicianNotes!.trim().isNotEmpty) ...[
                          RepairHubCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CATATAN TEKNISI',
                                  style: AppTypography.label(
                                    color: AppColors.mutedInk,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Container(
                                  padding: const EdgeInsets.only(
                                    left: AppSpacing.md,
                                  ),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      left: BorderSide(
                                        color: AppColors.primary,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    '"${tx.technicianNotes!}"',
                                    style: AppTypography.body(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.base),
                        ],

                        // Rincian layanan (read-only itemized rows)
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppRadius.cardAll,
                            border: Border.all(color: AppColors.hairline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(AppSpacing.base),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'RINCIAN LAYANAN',
                                      style: AppTypography.label(
                                        color: AppColors.mutedInk,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    ...tx.details.map(
                                      (detail) => Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: AppSpacing.sm,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    detail.itemName,
                                                    style: AppTypography
                                                        .bodySemibold(),
                                                  ),
                                                  const SizedBox(
                                                    height: AppSpacing.xs,
                                                  ),
                                                  Text(
                                                    '${detail.quantity} × ${RupiahText.format(detail.unitPrice)}',
                                                    style: AppTypography.monoSm(),
                                                  ),
                                                  if (detail.notes != null &&
                                                      detail.notes!
                                                          .isNotEmpty) ...[
                                                    const SizedBox(
                                                      height: AppSpacing.xs,
                                                    ),
                                                    Text(
                                                      'Catatan: ${detail.notes}',
                                                      style:
                                                          AppTypography.caption(),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.sm,
                                            ),
                                            RupiahText(
                                              amount: detail.subtotal,
                                              style: AppTypography.mono(),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const DashedHairlineDivider(
                                horizontalMargin: AppSpacing.base,
                              ),
                              Padding(
                                padding: const EdgeInsets.all(AppSpacing.base),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Perkiraan awal',
                                          style: AppTypography.body(
                                            color: AppColors.mutedInk,
                                          ),
                                        ),
                                        RupiahText(
                                          amount: tx.estimatedTotal,
                                          style: AppTypography.mono(),
                                        ),
                                      ],
                                    ),
                                    if (showFinalCost) ...[
                                      const SizedBox(height: AppSpacing.sm),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Biaya akhir',
                                            style:
                                                AppTypography.bodySemibold(),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.sm,
                                              vertical: AppSpacing.xs,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.accent,
                                              borderRadius: AppRadius.smAll,
                                            ),
                                            child: RupiahText(
                                              amount: tx.finalCost!,
                                              style: AppTypography.mono(
                                                color: AppColors.onAccent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.base),

                        // Foto kerusakan & keluhan (ALWAYS shown)
                        RepairHubCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'FOTO KERUSAKAN & KELUHAN',
                                style: AppTypography.label(
                                  color: AppColors.mutedInk,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Semantics(
                                    button: true,
                                    label: 'Perbesar foto kerusakan',
                                    child: AppPressable(
                                      onTap: () => showPhotoLightbox(
                                        context: context,
                                        heroTag: photoHeroTag,
                                        imageChild: DevicePhotoBox(
                                          presetId: tx.devicePhotoPreset,
                                          imageUrl: tx.devicePhotoUrl,
                                          size: null,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                      borderRadius: AppRadius.buttonAll,
                                      child: Hero(
                                        tag: photoHeroTag,
                                        child: DevicePhotoBox(
                                          presetId: tx.devicePhotoPreset,
                                          imageUrl: tx.devicePhotoUrl,
                                          size: 80,
                                          showZoomBadge: true,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      tx.problemDescription,
                                      style: AppTypography.body(),
                                    ),
                                  ),
                                ],
                              ),
                              if (tx.status.canCustomerReplacePhoto) ...[
                                const SizedBox(height: AppSpacing.md),
                                AppOutlinedButton(
                                  label: 'Ganti foto perangkat',
                                  icon: Icons.photo_camera_rounded,
                                  fullWidth: false,
                                  minHeight: 48,
                                  onPressed: () => _replacePhoto(context, tx),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Sticky Cancel Button for pending & accepted
                SlipVisibility(
                  visible: tx.status.canCustomerCancel,
                  axisAlignment: 1.0,
                  maintainState: false,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screen,
                      vertical: AppSpacing.md,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.paper,
                      border: Border(
                        top: BorderSide(color: AppColors.hairline, width: 1),
                      ),
                    ),
                    child: AppOutlinedButton(
                      label: 'Batalkan pengajuan',
                      onPressed: () => _confirmCancel(context, tx),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
