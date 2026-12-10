import 'package:flutter/material.dart';

import '../../core/motion/app_haptics.dart';
import '../../core/motion/app_motion.dart';
import '../../core/motion/app_sheet.dart';
import '../../core/motion/pressable.dart';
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
import '../../core/widgets/offline_banner.dart';
import '../../core/widgets/ticket_stub_card.dart';
import '../../models/transaction_model.dart';
import '../../state/repairhub_store.dart';
import '../shared/notifications_screen.dart';
import 'admin_ticket_detail_screen.dart';

class AdminQueueScreen extends StatefulWidget {
  const AdminQueueScreen({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  State<AdminQueueScreen> createState() => _AdminQueueScreenState();
}

class _AdminQueueScreenState extends State<AdminQueueScreen> {
  RepairStatus _selectedStatus = RepairStatus.pending;
  final Set<int> _collapsingIds = <int>{};

  static const List<(RepairStatus, String)> _queueTabs = <(RepairStatus, String)>[
    (RepairStatus.pending, 'Baru'),
    (RepairStatus.accepted, 'Diterima'),
    (RepairStatus.inProgress, 'Diperbaiki'),
    (RepairStatus.waitingPayment, 'Bayar'),
  ];

  void _openDetail(RepairTransaction tx) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminTicketDetailScreen(
          store: widget.store,
          transactionId: tx.id,
          heroTagPrefix: 'queue_',
        ),
      ),
    );
  }

  Future<void> _handleRejectFromCard(RepairTransaction tx) async {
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
                      'Contoh: Suku cadang layar original sedang kosong di distributor.',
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
      setState(() => _collapsingIds.add(tx.id));
      final err = await widget.store.rejectTransaction(
        tx.id,
        rejectionReason: confirmedReason,
      );
      if (mounted) {
        setState(() => _collapsingIds.remove(tx.id));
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
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (BuildContext context, _) {
        final int pendingCount =
            widget.store.queueCountForStatus(RepairStatus.pending);
        final double totalRevenue = widget.store.adminTotalRevenue;
        final int totalCustomers = widget.store.totalCustomersCount;
        final int activeItems = widget.store.activeItems.length;
        final int unreadCount = widget.store.unreadNotificationsCount;
        final list = widget.store.transactionsByStatus(_selectedStatus);

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // AppBar: "Antrean" + lime pending count badge + bell icon
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.lg,
                  AppSpacing.screen,
                  AppSpacing.base,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text('Antrean', style: AppTypography.display()),
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: AppRadius.fullAll,
                          ),
                          child: SwapSwitcher(
                            child: Text(
                              '$pendingCount',
                              key: ValueKey<int>(pendingCount),
                              style: AppTypography.monoSm(
                                color: AppColors.onAccent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    AppSquareIconButton(
                      icon: Icons.notifications_rounded,
                      semanticLabel: 'Notifikasi teknisi',
                      showUnreadDot: unreadCount > 0,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                NotificationsScreen(store: widget.store),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              Padding(
                padding: AppSpacing.screenPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OfflineConnectionBanner(store: widget.store),
                    // Static Compact Summary Card (2-column inline metrics, NO count-up)
                    RepairHubCard(
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PENDAPATAN SELESAI',
                                style: AppTypography.label(
                                  color: AppColors.mutedInk,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  borderRadius: AppRadius.smAll,
                                ),
                                child: Text(
                                  RupiahText.format(totalRevenue),
                                  style: AppTypography.mono(
                                    color: AppColors.onAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Container(
                              padding:
                                  const EdgeInsets.only(left: AppSpacing.md),
                              decoration: const BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: AppColors.hairline,
                                    width: 1,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'PELANGGAN · LAYANAN AKTIF',
                                    style: AppTypography.label(
                                      color: AppColors.mutedInk,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    '$totalCustomers · $activeItems',
                                    style: AppTypography.mono(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.base),

                    // Segmented Scrollable Status Strip: Baru, Diterima, Diperbaiki, Bayar
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.buttonAll,
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _queueTabs.map((entry) {
                            final status = entry.$1;
                            final title = entry.$2;
                            final count =
                                widget.store.queueCountForStatus(status);
                            final selected = _selectedStatus == status;
                            final motion = AppMotion.of(context);

                            return AppPressable(
                              minHeight: 48,
                              minWidth: 48,
                              borderRadius: AppRadius.mdAll,
                              onTap: () {
                                if (selected) return;
                                AppHaptics.selectionClick();
                                setState(() => _selectedStatus = status);
                              },
                              child: AnimatedContainer(
                                duration: motion.stateChange,
                                curve: motion.stateChangeCurve,
                                constraints: const BoxConstraints(minHeight: 48),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.tintTeal
                                      : AppColors.surface,
                                  borderRadius: AppRadius.mdAll,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      title,
                                      style: selected
                                          ? AppTypography.bodySemibold(
                                              color: AppColors.primary,
                                            )
                                          : AppTypography.bodyMedium(
                                              color: AppColors.mutedInk,
                                            ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    SwapSwitcher(
                                      child: Text(
                                        '$count',
                                        key: ValueKey<int>(count),
                                        style: AppTypography.monoSm(
                                          color: selected
                                              ? AppColors.primary
                                              : AppColors.mutedInk,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.base),

              // Queue cards
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  onRefresh: () async {
                    await widget.store.refreshAll();
                  },
                  child: SwapSwitcher(
                    alignment: Alignment.topCenter,
                    child: list.isEmpty
                        ? ListView(
                            key: ValueKey<String>(
                                'empty_${_selectedStatus.name}'),
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: AppSpacing.screenPadding,
                            children: [
                              Text(
                                'Belum ada tiket pada tahap ${_selectedStatus.label}.',
                                style: AppTypography.body(
                                  color: AppColors.mutedInk,
                                ),
                              ),
                            ],
                          )
                        : _AnimatedQueueList(
                            key: ValueKey<String>('tab_${_selectedStatus.name}'),
                            items: list,
                            status: _selectedStatus,
                            onOpenDetail: _openDetail,
                            onAccept: (tx) async {
                              final err =
                                  await widget.store.acceptTransaction(tx.id);
                              if (err != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(err),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                            onRejectTap: _handleRejectFromCard,
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnimatedQueueList extends StatefulWidget {
  const _AnimatedQueueList({
    super.key,
    required this.items,
    required this.status,
    required this.onOpenDetail,
    required this.onAccept,
    required this.onRejectTap,
  });

  final List<RepairTransaction> items;
  final RepairStatus status;
  final ValueChanged<RepairTransaction> onOpenDetail;
  final ValueChanged<RepairTransaction> onAccept;
  final Future<void> Function(RepairTransaction) onRejectTap;

  @override
  State<_AnimatedQueueList> createState() => _AnimatedQueueListState();
}

class _AnimatedQueueListState extends State<_AnimatedQueueList>
    with TickerProviderStateMixin {
  final Set<int> _exitingIds = <int>{};
  final Set<int> _hiddenAfterExit = <int>{};

  @override
  Widget build(BuildContext context) {
    final visibleItems = widget.items
        .where((tx) => !_hiddenAfterExit.contains(tx.id))
        .toList(growable: false);

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        0,
        AppSpacing.screen,
        AppSpacing.lg,
      ),
      itemCount: visibleItems.length,
      itemBuilder: (BuildContext ctx, int idx) {
        final tx = visibleItems[idx];
        final bool isExiting = _exitingIds.contains(tx.id);

        return SlipVisibility(
          key: ValueKey<int>(tx.id),
          visible: !isExiting,
          maintainState: false,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _QueueCard(
              tx: tx,
              onTap: () => widget.onOpenDetail(tx),
              onAccept: () => _animateExitThenAccept(tx),
              onReject: () => widget.onRejectTap(tx),
            ),
          ),
        );
      },
    );
  }

  void _animateExitThenAccept(RepairTransaction tx) {
    if (_exitingIds.contains(tx.id)) return;
    AppHaptics.lightImpact();

    final motion = AppMotion.of(context);
    if (motion.reducedMotion) {
      widget.onAccept(tx);
      return;
    }

    setState(() => _exitingIds.add(tx.id));
    final controller = AnimationController(
      vsync: this,
      duration: motion.expand,
    );
    controller.forward().whenComplete(() {
      controller.dispose();
      if (mounted) {
        setState(() => _hiddenAfterExit.add(tx.id));
        widget.onAccept(tx);
      }
    });
  }
}

class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.tx,
    required this.onTap,
    required this.onAccept,
    required this.onReject,
  });

  final RepairTransaction tx;
  final VoidCallback onTap;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final bool isPending = tx.status == RepairStatus.pending;
    final bool isPayment = tx.status == RepairStatus.waitingPayment;

    return TicketStubCard(
      onTap: onTap,
      header: Row(
        children: [
          CustomerAvatar(initials: tx.customerInitials, size: 36),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.customerName,
                  style: AppTypography.bodySemibold(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Hero(
                  tag: 'queue_ticket_code_${tx.id}',
                  child: Material(
                    type: MaterialType.transparency,
                    child: Text(
                      '${tx.transactionCode} · ${AppDateFormatter.relative(tx.submittedAt)}',
                      style: AppTypography.monoSm(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!isPending) ...[
            const SizedBox(width: AppSpacing.sm),
            StatusPill(
              status: tx.status,
              compact: true,
              heroTag: 'queue_ticket_status_${tx.id}',
            ),
          ],
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${tx.deviceFullName} · ${tx.servicesSummary}',
            style: AppTypography.bodySemibold(),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (isPayment && tx.finalCost != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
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
                  prefix: 'Total ',
                  style: AppTypography.mono(color: AppColors.onAccent),
                ),
              ),
            )
          else
            RupiahText(
              amount: tx.estimatedTotal,
              prefix: 'Est. ',
              style: AppTypography.mono(),
            ),
          const SizedBox(height: AppSpacing.base),
          if (isPending)
            Row(
              children: [
                Expanded(
                  child: AppOutlinedButton(
                    label: 'Tolak',
                    minHeight: 48,
                    onPressed: onReject,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppPrimaryButton(
                    label: 'Terima',
                    onPressed: onAccept,
                  ),
                ),
              ],
            )
          else
            AppOutlinedButton(
              label: 'Kelola tiket',
              foregroundColor: AppColors.primary,
              minHeight: 48,
              onPressed: onTap,
            ),
        ],
      ),
    );
  }
}
