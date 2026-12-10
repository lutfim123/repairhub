import 'package:flutter/material.dart';

import '../../core/motion/app_sheet.dart';
import '../../core/motion/rupiah_text.dart';
import '../../core/motion/status_pill.dart';
import '../../core/motion/swap_switcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_filter_chip.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/widgets/ticket_stub_card.dart';
import '../../models/transaction_model.dart';
import '../../state/repairhub_store.dart';
import 'service_detail_screen.dart';

enum _TicketGroupFilter { all, active, history }

class CustomerTicketsScreen extends StatefulWidget {
  const CustomerTicketsScreen({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  State<CustomerTicketsScreen> createState() => _CustomerTicketsScreenState();
}

class _CustomerTicketsScreenState extends State<CustomerTicketsScreen> {
  final TextEditingController _searchController = TextEditingController();
  _TicketGroupFilter _groupFilter = _TicketGroupFilter.all;
  RepairStatus? _specificStatus;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openStatusFilterSheet() async {
    await showAppSheet<void>(
      context: context,
      title: 'Filter status',
      builder: (BuildContext sheetContext) {
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            AppFilterChip(
              label: 'Semua',
              selected: _specificStatus == null,
              unselectedColor: AppColors.paper,
              onTap: () {
                setState(() => _specificStatus = null);
                Navigator.of(sheetContext).pop();
              },
            ),
            ...RepairStatus.values.map(
              (status) => AppFilterChip(
                label: status.label,
                selected: _specificStatus == status,
                unselectedColor: AppColors.paper,
                onTap: () {
                  setState(() => _specificStatus = status);
                  Navigator.of(sheetContext).pop();
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleRefresh() async {
    await widget.store.refreshAll();
  }

  void _openDetail(RepairTransaction tx) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ServiceDetailScreen(
          store: widget.store,
          transactionId: tx.id,
          heroTagPrefix: 'tickets_',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (BuildContext context, _) {
        final q = _searchController.text.trim().toLowerCase();
        final all = widget.store.customerTransactions.where((tx) {
          if (_specificStatus != null && tx.status != _specificStatus) {
            return false;
          }
          if (_groupFilter == _TicketGroupFilter.active &&
              !tx.status.isActive) {
            return false;
          }
          if (_groupFilter == _TicketGroupFilter.history &&
              tx.status.isActive) {
            return false;
          }
          if (q.isNotEmpty) {
            final hay =
                '${tx.transactionCode} ${tx.deviceFullName} ${tx.servicesSummary} ${tx.problemDescription}'
                    .toLowerCase();
            if (!hay.contains(q)) return false;
          }
          return true;
        }).toList(growable: false);

        final activeList =
            all.where((tx) => tx.status.isActive).toList(growable: false);
        final historyList =
            all.where((tx) => !tx.status.isActive).toList(growable: false);

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // AppBar title
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.lg,
                  AppSpacing.screen,
                  AppSpacing.base,
                ),
                child: Text('Servis Saya', style: AppTypography.display()),
              ),

              // Search Row + Tune Button
              Padding(
                padding: AppSpacing.screenPadding,
                child: Row(
                  children: [
                    Expanded(
                      child: AppSearchField(
                        controller: _searchController,
                        hintText: 'Cari kode tiket, perangkat, atau keluhan',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppSquareIconButton(
                      icon: Icons.tune_rounded,
                      size: 52,
                      semanticLabel: 'Filter status atau tanggal',
                      onTap: _openStatusFilterSheet,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.base),

              // Filter Chips: Semua, Aktif, Riwayat
              Padding(
                padding: AppSpacing.screenPadding,
                child: Row(
                  children: [
                    AppFilterChip(
                      label: 'Semua',
                      selected: _groupFilter == _TicketGroupFilter.all,
                      onTap: () => setState(
                          () => _groupFilter = _TicketGroupFilter.all),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppFilterChip(
                      label: 'Aktif',
                      selected: _groupFilter == _TicketGroupFilter.active,
                      onTap: () => setState(
                          () => _groupFilter = _TicketGroupFilter.active),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppFilterChip(
                      label: 'Riwayat',
                      selected: _groupFilter == _TicketGroupFilter.history,
                      onTap: () => setState(
                          () => _groupFilter = _TicketGroupFilter.history),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.base),

              OfflineConnectionBanner(
                store: widget.store,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  0,
                  AppSpacing.screen,
                  AppSpacing.base,
                ),
              ),

              // Ticket list with RefreshIndicator + cross-fade on filter change
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  onRefresh: _handleRefresh,
                  child: SwapSwitcher(
                    alignment: Alignment.topCenter,
                    child: all.isEmpty
                        ? ListView(
                            key: const ValueKey<String>('empty'),
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: AppSpacing.screenPadding,
                            children: [
                              Text(
                                'Belum ada tiket servis yang cocok dengan filter.',
                                style: AppTypography.body(
                                  color: AppColors.mutedInk,
                                ),
                              ),
                            ],
                          )
                        : ListView(
                            key: ValueKey<String>(
                              'tickets_${_groupFilter.name}_${_specificStatus?.name}_${_searchController.text}',
                            ),
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.screen,
                              0,
                              AppSpacing.screen,
                              AppSpacing.lg,
                            ),
                            children: [
                              if (activeList.isNotEmpty) ...[
                                Text(
                                  'AKTIF',
                                  style: AppTypography.label(
                                      color: AppColors.mutedInk),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                ...activeList.map(
                                  (tx) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.md,
                                    ),
                                    child: _CustomerTicketCard(
                                      tx: tx,
                                      onTap: () => _openDetail(tx),
                                    ),
                                  ),
                                ),
                              ],
                              if (historyList.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'RIWAYAT',
                                  style: AppTypography.label(
                                      color: AppColors.mutedInk),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                ...historyList.map(
                                  (tx) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.md,
                                    ),
                                    child: _CustomerTicketCard(
                                      tx: tx,
                                      onTap: () => _openDetail(tx),
                                    ),
                                  ),
                                ),
                              ],
                            ],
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

class _CustomerTicketCard extends StatelessWidget {
  const _CustomerTicketCard({
    required this.tx,
    required this.onTap,
  });

  final RepairTransaction tx;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isPayment = tx.status == RepairStatus.waitingPayment;
    final bool hasFinal = tx.finalCost != null &&
        (tx.status == RepairStatus.waitingPayment ||
            tx.status == RepairStatus.completed);
    final num displayPrice = hasFinal ? tx.finalCost! : tx.estimatedTotal;
    final String prefix = hasFinal ? (isPayment ? 'Total ' : '') : 'Est. ';
    final Color priceColor =
        tx.status == RepairStatus.rejected || tx.status == RepairStatus.cancelled
            ? AppColors.mutedInk
            : AppColors.ink;

    return TicketStubCard(
      onTap: onTap,
      header: Row(
        children: [
          Expanded(
            child: Hero(
              tag: 'tickets_ticket_code_${tx.id}',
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
            heroTag: 'tickets_ticket_status_${tx.id}',
          ),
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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                AppDateFormatter.shortDate(tx.submittedAt),
                style: AppTypography.monoSm(),
              ),
              if (isPayment)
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
                    amount: displayPrice,
                    prefix: 'Total ',
                    style: AppTypography.mono(color: AppColors.onAccent),
                  ),
                )
              else
                RupiahText(
                  amount: displayPrice,
                  prefix: prefix,
                  style: AppTypography.mono(color: priceColor),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
