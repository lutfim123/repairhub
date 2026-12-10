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
import '../../core/widgets/customer_avatar.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/widgets/ticket_stub_card.dart';
import '../../models/transaction_model.dart';
import '../../state/repairhub_store.dart';
import 'admin_ticket_detail_screen.dart';

class AdminAllServicesScreen extends StatefulWidget {
  const AdminAllServicesScreen({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  State<AdminAllServicesScreen> createState() => _AdminAllServicesScreenState();
}

class _AdminAllServicesScreenState extends State<AdminAllServicesScreen> {
  final TextEditingController _searchController = TextEditingController();
  RepairStatus? _selectedStatus; // null = Semua
  DateTime? _dateFrom;
  DateTime? _dateTo;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openDateFilterSheet() async {
    DateTime? tempFrom = _dateFrom;
    DateTime? tempTo = _dateTo;

    await showAppSheet<void>(
      context: context,
      title: 'Filter tanggal',
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setSheetState) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _DatePickerField(
                        label: 'Dari tanggal',
                        value: tempFrom,
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: tempFrom ?? DateTime(2026, 11, 18),
                            firstDate: DateTime(2025),
                            lastDate: DateTime(2027, 12, 31),
                          );
                          if (picked != null) {
                            setSheetState(() => tempFrom = picked);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _DatePickerField(
                        label: 'Sampai tanggal',
                        value: tempTo,
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: tempTo ?? DateTime(2026, 12, 3),
                            firstDate: DateTime(2025),
                            lastDate: DateTime(2027, 12, 31),
                          );
                          if (picked != null) {
                            setSheetState(() => tempTo = picked);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.base),
                Row(
                  children: [
                    Expanded(
                      child: AppOutlinedButton(
                        label: 'Reset',
                        onPressed: () {
                          setState(() {
                            _dateFrom = null;
                            _dateTo = null;
                          });
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppPrimaryButton(
                        label: 'Terapkan',
                        onPressed: () {
                          setState(() {
                            _dateFrom = tempFrom;
                            _dateTo = tempTo;
                          });
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openDetail(RepairTransaction tx) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminTicketDetailScreen(
          store: widget.store,
          transactionId: tx.id,
          heroTagPrefix: 'all_services_',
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
        final list = widget.store.allTransactions.where((tx) {
          if (_selectedStatus != null && tx.status != _selectedStatus) {
            return false;
          }
          if (_dateFrom != null) {
            final fromDay =
                DateTime(_dateFrom!.year, _dateFrom!.month, _dateFrom!.day);
            if (tx.submittedAt.isBefore(fromDay)) return false;
          }
          if (_dateTo != null) {
            final toEnd = DateTime(
                _dateTo!.year, _dateTo!.month, _dateTo!.day, 23, 59, 59);
            if (tx.submittedAt.isAfter(toEnd)) return false;
          }
          if (q.isNotEmpty) {
            final hay =
                '${tx.transactionCode} ${tx.customerName} ${tx.deviceFullName} ${tx.servicesSummary}'
                    .toLowerCase();
            if (!hay.contains(q)) return false;
          }
          return true;
        }).toList(growable: false);

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.lg,
                  AppSpacing.screen,
                  AppSpacing.base,
                ),
                child: Text('Semua Servis', style: AppTypography.display()),
              ),

              // Search Row + Date Filter Icon Button
              Padding(
                padding: AppSpacing.screenPadding,
                child: Row(
                  children: [
                    Expanded(
                      child: AppSearchField(
                        controller: _searchController,
                        hintText: 'Cari kode tiket, pelanggan, atau perangkat',
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppSquareIconButton(
                      icon: Icons.tune_rounded,
                      size: 52,
                      semanticLabel: 'Filter rentang tanggal',
                      onTap: _openDateFilterSheet,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.base),

              // Scrollable Filter Chips covering all 7 API statuses
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: AppSpacing.screenPadding,
                  children: [
                    AppFilterChip(
                      label: 'Semua',
                      selected: _selectedStatus == null,
                      onTap: () => setState(() => _selectedStatus = null),
                    ),
                    ...RepairStatus.values.map(
                      (st) => Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.sm),
                        child: AppFilterChip(
                          label: st.label,
                          selected: _selectedStatus == st,
                          onTap: () => setState(() => _selectedStatus = st),
                        ),
                      ),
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

              // List of all matching tickets (cross-fade 120ms)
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
                            key: const ValueKey<String>('empty'),
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: AppSpacing.screenPadding,
                            children: [
                              Text(
                                'Tidak ada transaksi servis yang cocok.',
                                style: AppTypography.body(
                                  color: AppColors.mutedInk,
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            key: ValueKey<String>(
                              'all_${_selectedStatus?.name}_${_searchController.text}_${_dateFrom}_$_dateTo',
                            ),
                            physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screen,
                            0,
                            AppSpacing.screen,
                            AppSpacing.lg,
                          ),
                          itemCount: list.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (BuildContext ctx, int idx) {
                            final tx = list[idx];
                            final bool hasFinal = tx.finalCost != null &&
                                (tx.status == RepairStatus.completed ||
                                    tx.status == RepairStatus.waitingPayment);
                            final num amount =
                                hasFinal ? tx.finalCost! : tx.estimatedTotal;
                            final String prefix = hasFinal ? '' : 'Est. ';
                            final bool mutedPrice =
                                tx.status == RepairStatus.rejected ||
                                    tx.status == RepairStatus.cancelled;

                            return TicketStubCard(
                              onTap: () => _openDetail(tx),
                              header: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Hero(
                                          tag: 'all_services_ticket_code_${tx.id}',
                                          child: Material(
                                            type: MaterialType.transparency,
                                            child: Text(
                                              tx.transactionCode,
                                              style: AppTypography.monoSm(),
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
                                        heroTag:
                                            'all_services_ticket_status_${tx.id}',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Row(
                                    children: [
                                      CustomerAvatar(
                                        initials: tx.customerInitials,
                                        size: 32,
                                        useAccent:
                                            tx.status == RepairStatus.completed,
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Text(
                                          tx.customerName,
                                          style: AppTypography.bodySemibold(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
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
                                  const SizedBox(height: AppSpacing.sm),
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: AppSpacing.sm,
                                    runSpacing: AppSpacing.xs,
                                    children: [
                                      Text(
                                        AppDateFormatter.shortDate(
                                          tx.submittedAt,
                                        ),
                                        style: AppTypography.monoSm(),
                                      ),
                                      if (hasFinal)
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
                                            amount: amount,
                                            style: AppTypography.mono(
                                              color: AppColors.onAccent,
                                            ),
                                          ),
                                        )
                                      else
                                        RupiahText(
                                          amount: amount,
                                          prefix: prefix,
                                          style: AppTypography.mono(
                                            color: mutedPrice
                                                ? AppColors.mutedInk
                                                : AppColors.ink,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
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

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: AppTypography.label(color: AppColors.mutedInk),
        ),
        const SizedBox(height: AppSpacing.xs),
        InkWell(
          onTap: onTap,
          borderRadius: AppRadius.buttonAll,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: AppRadius.buttonAll,
              border: Border.all(color: AppColors.hairline),
            ),
            alignment: Alignment.centerLeft,
            child: Text(
              value == null
                  ? 'Pilih tanggal'
                  : AppDateFormatter.shortDate(value!),
              style: AppTypography.monoSm(
                color: value == null ? AppColors.mutedInk : AppColors.ink,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
