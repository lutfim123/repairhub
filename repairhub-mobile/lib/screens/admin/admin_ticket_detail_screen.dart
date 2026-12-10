import 'package:flutter/material.dart';

import '../../core/motion/app_haptics.dart';
import '../../core/motion/app_sheet.dart';
import '../../core/motion/photo_lightbox.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/progress_rail.dart';
import '../../core/motion/rupiah_text.dart';
import '../../core/motion/slip_visibility.dart';
import '../../core/motion/status_pill.dart';
import '../../core/motion/swap_switcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/customer_avatar.dart';
import '../../core/widgets/device_photo_box.dart';
import '../../core/widgets/ticket_stub_card.dart';
import '../../models/transaction_model.dart';
import '../../state/repairhub_store.dart';

class AdminTicketDetailScreen extends StatefulWidget {
  const AdminTicketDetailScreen({
    super.key,
    required this.store,
    required this.transactionId,
    this.heroTagPrefix = 'detail_',
  });

  final RepairHubStore store;
  final int transactionId;
  final String heroTagPrefix;

  @override
  State<AdminTicketDetailScreen> createState() =>
      _AdminTicketDetailScreenState();
}

class _AdminTicketDetailScreenState extends State<AdminTicketDetailScreen> {
  late final TextEditingController _notesController;
  late final TextEditingController _finalCostController;
  String? _costError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final tx = widget.store.transactionById(widget.transactionId);
    _notesController = TextEditingController(text: tx?.technicianNotes ?? '');
    _finalCostController = TextEditingController(
      text: tx?.finalCost != null
          ? tx!.finalCost!.round().toString()
          : (tx?.estimatedTotal.round().toString() ?? ''),
    );
  }

  @override
  void dispose() {
    _notesController.dispose();
    _finalCostController.dispose();
    super.dispose();
  }

  double? _validateCost() {
    final raw = _finalCostController.text.replaceAll('.', '').trim();
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed < 0) {
      setState(() => _costError = 'Masukkan biaya akhir yang valid.');
      return null;
    }
    setState(() => _costError = null);
    return parsed;
  }

  Future<void> _openRejectSheet(RepairTransaction tx) async {
    final reasonCtrl = TextEditingController();
    String? errorText;

    final String? confirmedReason = await showAppSheet<String>(
      context: context,
      title: 'Tolak pengajuan',
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Alasan penolakan (wajib)',
                  controller: reasonCtrl,
                  hintText:
                      'Contoh: Suku cadang layar original sedang kosong dari distributor resmi.',
                  maxLines: 3,
                  fillColor: AppColors.paper,
                  errorText: errorText,
                  onChanged: (_) {
                    if (errorText != null) {
                      setSheetState(() => errorText = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.base),
                AppOutlinedButton(
                  label: 'Konfirmasi tolak',
                  foregroundColor: AppColors.statusDitolakText,
                  borderColor: AppColors.statusDitolakText,
                  pressedBackgroundColor: AppColors.statusDitolakBg,
                  onPressed: () {
                    final reason = reasonCtrl.text.trim();
                    if (reason.isEmpty) {
                      setSheetState(() => errorText =
                          'Alasan penolakan wajib diisi saat menolak permintaan servis.');
                      return;
                    }
                    Navigator.of(sheetContext).pop(reason);
                  },
                ),
              ],
            );
          },
        );
      },
    );

    reasonCtrl.dispose();
    if (confirmedReason != null && mounted) {
      setState(() => _saving = true);
      final err = await widget.store.rejectTransaction(
        tx.id,
        rejectionReason: confirmedReason,
        technicianNotes: _notesController.text,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _handlePrimaryAction(RepairTransaction tx) async {
    if (_saving) return;
    String? err;
    switch (tx.status) {
      case RepairStatus.pending:
        AppHaptics.lightImpact();
        setState(() => _saving = true);
        err = await widget.store.acceptTransaction(
          tx.id,
          technicianNotes: _notesController.text,
        );
      case RepairStatus.accepted:
        setState(() => _saving = true);
        err = await widget.store.updateTransactionStatus(
          tx.id,
          targetStatus: RepairStatus.inProgress,
          technicianNotes: _notesController.text,
        );
      case RepairStatus.inProgress:
        final cost = _validateCost();
        if (cost == null) return;
        setState(() => _saving = true);
        err = await widget.store.updateTransactionStatus(
          tx.id,
          targetStatus: RepairStatus.waitingPayment,
          technicianNotes: _notesController.text,
          finalCost: cost,
        );
      case RepairStatus.waitingPayment:
        final cost = _validateCost();
        if (cost == null) return;
        AppHaptics.lightImpact();
        setState(() => _saving = true);
        err = await widget.store.updateTransactionStatus(
          tx.id,
          targetStatus: RepairStatus.completed,
          technicianNotes: _notesController.text,
          finalCost: cost,
        );
      case RepairStatus.completed:
      case RepairStatus.rejected:
      case RepairStatus.cancelled:
        return;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleCompleteDirectly(RepairTransaction tx) async {
    if (_saving) return;
    final cost = _validateCost();
    if (cost == null) return;
    AppHaptics.lightImpact();
    setState(() => _saving = true);
    final err = await widget.store.updateTransactionStatus(
      tx.id,
      targetStatus: RepairStatus.completed,
      technicianNotes: _notesController.text,
      finalCost: cost,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _nextStepHint(RepairStatus status) => switch (status) {
        RepairStatus.pending => 'Berikutnya: Konfirmasi',
        RepairStatus.accepted => 'Berikutnya: Pengerjaan',
        RepairStatus.inProgress => 'Berikutnya: Pembayaran',
        RepairStatus.waitingPayment => 'Berikutnya: Selesai',
        _ => '',
      };

  String _primaryCtaLabel(RepairStatus status) => switch (status) {
        RepairStatus.pending => 'Terima',
        RepairStatus.accepted => 'Mulai dikerjakan',
        RepairStatus.inProgress => 'Minta pembayaran',
        RepairStatus.waitingPayment => 'Tandai selesai',
        _ => '',
      };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (BuildContext context, _) {
        final tx = widget.store.transactionById(widget.transactionId);
        if (tx == null) {
          return Scaffold(
            backgroundColor: AppColors.paper,
            body: SafeArea(
              child: Center(
                child: Text(
                  'Tiket servis tidak ditemukan.',
                  style: AppTypography.body(color: AppColors.mutedInk),
                ),
              ),
            ),
          );
        }

        final bool isFinal = tx.status.isFinal;
        final bool showCostField = tx.status == RepairStatus.inProgress ||
            tx.status == RepairStatus.waitingPayment;
        final bool showRail = tx.status.progressStep > 0;
        final bool hasPhone =
            tx.customerPhone != null && tx.customerPhone!.trim().isNotEmpty;
        final String addressText =
            (tx.customerAddress == null || tx.customerAddress!.trim().isEmpty)
                ? 'Alamat belum diisi'
                : tx.customerAddress!;
        final String photoHeroTag = 'admin_photo_${tx.id}';

        return Scaffold(
          backgroundColor: AppColors.paper,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // AppBar: back arrow + mono ticket code + StatusPill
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
                        semanticLabel: 'Kembali ke antrean',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Hero(
                          tag: '${widget.heroTagPrefix}ticket_code_${tx.id}',
                          child: Material(
                            type: MaterialType.transparency,
                            child: Text(
                              tx.transactionCode,
                              style: AppTypography.mono(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      StatusPill(
                        status: tx.status,
                        compact: true,
                        heroTag: '${widget.heroTagPrefix}ticket_status_${tx.id}',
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
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showRail) ...[
                          RepairHubCard(
                            child: ProgressRail(
                              currentStep: tx.status.progressStep,
                              showStepLabels: true,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.base),
                        ],

                        // Customer Block
                        RepairHubCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  CustomerAvatar(
                                    initials: tx.customerInitials,
                                    size: 48,
                                    useAccent: true,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tx.customerName,
                                          style: AppTypography.bodySemibold(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          hasPhone
                                              ? tx.customerPhone!
                                              : 'No. HP belum diisi',
                                          style: AppTypography.monoSm(),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (hasPhone) ...[
                                    const SizedBox(width: AppSpacing.sm),
                                    AppSquareIconButton(
                                      icon: Icons.call_rounded,
                                      semanticLabel:
                                          'Hubungi ${tx.customerName}',
                                      backgroundColor: AppColors.tintTeal,
                                      iconColor: AppColors.primary,
                                      onTap: () {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Menghubungi ${tx.customerPhone}',
                                            ),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              const DashedHairlineDivider(),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                addressText,
                                style: AppTypography.body(
                                  color: AppColors.mutedInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.base),

                        // Card: Keluhan & Foto Kerusakan (tap to enlarge)
                        RepairHubCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KELUHAN & FOTO',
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
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tx.deviceFullName,
                                          style: AppTypography.bodySemibold(),
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          tx.problemDescription,
                                          style: AppTypography.body(),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.base),

                        // Card: Read-only Rincian Layanan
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
                                                    style:
                                                        AppTypography.monoSm(),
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
                                child: Row(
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
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.base),

                        // Final State Card opens with Selip on final status
                        SlipVisibility(
                          visible: isFinal,
                          maintainState: false,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.base,
                            ),
                            child: RepairHubCard(
                              backgroundColor:
                                  tx.status == RepairStatus.rejected
                                      ? AppColors.statusDitolakBg
                                      : AppColors.surface,
                              child: switch (tx.status) {
                                RepairStatus.completed => Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'BIAYA AKHIR',
                                            style: AppTypography.label(
                                              color: AppColors.mutedInk,
                                            ),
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
                                              amount: tx.finalCost ??
                                                  tx.estimatedTotal,
                                              style: AppTypography.mono(
                                                color: AppColors.onAccent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (tx.completedAt != null) ...[
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          'Selesai: ${AppDateFormatter.dateTime(tx.completedAt!)}',
                                          style: AppTypography.monoSm(),
                                        ),
                                      ],
                                    ],
                                  ),
                                RepairStatus.rejected => Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'ALASAN PENOLAKAN',
                                        style: AppTypography.label(
                                          color: AppColors.statusDitolakText,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        tx.rejectionReason ?? '-',
                                        style: AppTypography.body(),
                                      ),
                                    ],
                                  ),
                                _ => Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'STATUS AKHIR',
                                        style: AppTypography.label(
                                          color: AppColors.mutedInk,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        'Pengajuan servis dibatalkan oleh pelanggan.',
                                        style: AppTypography.body(
                                          color: AppColors.mutedInk,
                                        ),
                                      ),
                                    ],
                                  ),
                              },
                            ),
                          ),
                        ),

                        // Section: Perbarui progres (closes with Selip when final)
                        SlipVisibility(
                          visible: !isFinal,
                          child: RepairHubCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'PERBARUI PROGRES',
                                      style: AppTypography.label(
                                        color: AppColors.mutedInk,
                                      ),
                                    ),
                                    Text(
                                      _nextStepHint(tx.status),
                                      style: AppTypography.body(
                                        color: AppColors.mutedInk,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                AppTextField(
                                  label: tx.status == RepairStatus.pending
                                      ? 'Catatan teknisi (opsional)'
                                      : 'Catatan teknisi',
                                  controller: _notesController,
                                  hintText:
                                      'Tulis kondisi perangkat atau suku cadang yang diganti',
                                  maxLines: 3,
                                  fillColor: AppColors.paper,
                                ),
                                SlipVisibility(
                                  visible: showCostField,
                                  child: Padding(
                                    padding: const EdgeInsets.only(
                                      top: AppSpacing.md,
                                    ),
                                    child: AppTextField(
                                      label: 'Biaya akhir (Rp)',
                                      controller: _finalCostController,
                                      mono: true,
                                      fillColor: AppColors.paper,
                                      keyboardType: TextInputType.number,
                                      errorText: _costError,
                                      onChanged: (_) {
                                        if (_costError != null) {
                                          setState(() => _costError = null);
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Sticky Bottom Action Bar (closes with Selip when final)
                SlipVisibility(
                  visible: !isFinal,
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
                    child: SwapSwitcher(
                      child: Column(
                        key: ValueKey<RepairStatus>(tx.status),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              if (tx.status == RepairStatus.pending) ...[
                                Expanded(
                                  child: AppOutlinedButton(
                                    label: 'Tolak',
                                    onPressed: _saving
                                        ? null
                                        : () => _openRejectSheet(tx),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                              ],
                              Expanded(
                                child: AppPrimaryButton(
                                  label: _primaryCtaLabel(tx.status),
                                  loading: _saving,
                                  onPressed: () => _handlePrimaryAction(tx),
                                ),
                              ),
                            ],
                          ),
                          if (tx.status == RepairStatus.inProgress) ...[
                            const SizedBox(height: AppSpacing.sm),
                            AppOutlinedButton(
                              label: 'Selesaikan langsung',
                              foregroundColor: AppColors.primary,
                              pressedBackgroundColor: AppColors.tintTeal,
                              minHeight: 48,
                              onPressed: _saving
                                  ? null
                                  : () => _handleCompleteDirectly(tx),
                            ),
                          ],
                        ],
                      ),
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
