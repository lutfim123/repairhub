import 'package:flutter/material.dart';

import '../../core/motion/pressable.dart';
import '../../core/motion/progress_rail.dart';
import '../../core/motion/rupiah_text.dart';
import '../../core/motion/status_pill.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_filter_chip.dart';
import '../../core/widgets/category_icon_tile.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/widgets/repairhub_wordmark.dart';
import '../../core/widgets/ticket_stub_card.dart';
import '../../models/transaction_model.dart';
import '../../state/repairhub_store.dart';
import '../shared/notifications_screen.dart';
import 'service_detail_screen.dart';
import 'submit_service_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(store: widget.store),
      ),
    );
  }

  void _openDetail(RepairTransaction tx) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ServiceDetailScreen(
          store: widget.store,
          transactionId: tx.id,
          heroTagPrefix: 'home_',
        ),
      ),
    );
  }

  void _openSubmitService() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubmitServiceScreen(store: widget.store),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (BuildContext context, _) {
        final user = widget.store.currentUser;
        final activeList = widget.store.customerActiveTransactions;
        final completedCount = widget.store.customerCompletedCount;
        final categories = widget.store.categories;
        final latestItems = widget.store.latestActiveItems;
        final unreadCount = widget.store.unreadNotificationsCount;

        return SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  onRefresh: () async {
                    await widget.store.refreshAll();
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.lg,
                      AppSpacing.screen,
                      AppSpacing.base,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header: "Halo, Rina" + Bell icon with unread orange dot
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text('Halo, ', style: AppTypography.display()),
                                  LimeHighlightSpan(text: user.firstName),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.base),
                            AppSquareIconButton(
                              icon: Icons.notifications_rounded,
                              semanticLabel: 'Notifikasi baru',
                              showUnreadDot: unreadCount > 0,
                              onTap: _openNotifications,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OfflineConnectionBanner(store: widget.store),

                      // Subtle single-line summary pill
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppRadius.fullAll,
                            border: Border.all(color: AppColors.hairline),
                          ),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${activeList.length}',
                                  style:
                                      AppTypography.monoSm(color: AppColors.ink),
                                ),
                                TextSpan(
                                  text: ' servis aktif · ',
                                  style: AppTypography.caption(),
                                ),
                                TextSpan(
                                  text: '$completedCount',
                                  style:
                                      AppTypography.monoSm(color: AppColors.ink),
                                ),
                                TextSpan(
                                  text: ' selesai',
                                  style: AppTypography.caption(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Hero: Active Ticket-Stub PageView or Empty State
                      if (activeList.isEmpty)
                        RepairHubCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Belum ada servis aktif',
                                style: AppTypography.title(),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Ajukan perbaikan perangkat elektronikmu dan pantau progresnya di sini.',
                                style: AppTypography.body(
                                  color: AppColors.mutedInk,
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        SizedBox(
                          height: 256,
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: activeList.length,
                            itemBuilder: (BuildContext ctx, int index) {
                              final tx = activeList[index];
                              return Padding(
                                padding: EdgeInsets.only(
                                  right: index == activeList.length - 1
                                      ? 0
                                      : AppSpacing.xs,
                                ),
                                child: _HomeActiveTicketCard(
                                  tx: tx,
                                  onDetailTap: () => _openDetail(tx),
                                ),
                              );
                            },
                          ),
                        ),
                        if (activeList.length > 1) ...[
                          const SizedBox(height: AppSpacing.sm),
                          AnimatedBuilder(
                            animation: _pageController,
                            builder: (BuildContext ctx, _) {
                              final double page = _pageController.hasClients
                                  ? (_pageController.page ?? 0.0)
                                  : 0.0;
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(activeList.length, (i) {
                                  final double dist =
                                      (page - i).abs().clamp(0.0, 1.0);
                                  final double width = 16.0 - (10.0 * dist);
                                  final Color dotColor = Color.lerp(
                                        AppColors.primary,
                                        AppColors.hairline,
                                        dist,
                                      ) ??
                                      AppColors.hairline;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    child: Container(
                                      width: width,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: dotColor,
                                        borderRadius: AppRadius.fullAll,
                                      ),
                                    ),
                                  );
                                }),
                              );
                            },
                          ),
                        ],
                      ],
                      const SizedBox(height: AppSpacing.lg),

                      // Section: "Mau servis apa?"
                      Text(
                        'MAU SERVIS APA?',
                        style: AppTypography.label(color: AppColors.mutedInk),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SizedBox(
                        height: 48,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: AppSpacing.sm),
                          itemBuilder: (BuildContext ctx, int idx) {
                            final cat = categories[idx];
                            return AppFilterChip(
                              label: cat.name,
                              icon: cat.iconKey.iconData,
                              selected: false,
                              uppercase: false,
                              onTap: () => widget.store
                                  .setCustomerTab(1, categoryFilter: cat.id),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Section: "Layanan terbaru"
                      Text(
                        'LAYANAN TERBARU',
                        style: AppTypography.label(color: AppColors.mutedInk),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ...latestItems.map((item) {
                        final String duration =
                            item.estimatedDuration ?? '1–2 Hari';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: AppPressable(
                            onTap: () => widget.store.setCustomerTab(
                              1,
                              categoryFilter: item.categoryId,
                            ),
                            backgroundColor: AppColors.surface,
                            pressedBackgroundColor: AppColors.paper,
                            border: Border.all(color: AppColors.hairline),
                            borderRadius: AppRadius.cardAll,
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                CategoryIconTile(
                                  icon: item.iconKey.iconData,
                                  size: 56,
                                  showBorder: false,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: AppTypography.bodySemibold(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        'Estimasi $duration',
                                        style: AppTypography.body(
                                          color: AppColors.mutedInk,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                RupiahText(
                                  amount: item.estimatedPrice,
                                  style: AppTypography.mono(),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                  ),
                ),
              ),

              // Sticky bottom CTA above NavigationBar
              Container(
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
                child: AppPrimaryButton(
                  label: 'Ajukan servis baru',
                  onPressed: _openSubmitService,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HomeActiveTicketCard extends StatelessWidget {
  const _HomeActiveTicketCard({
    required this.tx,
    required this.onDetailTap,
  });

  final RepairTransaction tx;
  final VoidCallback onDetailTap;

  @override
  Widget build(BuildContext context) {
    final int step = tx.status.progressStep;
    final String stepLabel =
        step >= 1 && step <= 5 ? ProgressRail.stepNames[step - 1] : '';
    final String duration = tx.details.isNotEmpty
        ? (tx.details.first.estimatedDuration ?? '1–2 Hari')
        : '1–2 Hari';

    return TicketStubCard(
      onTap: onDetailTap,
      header: Row(
        children: [
          Expanded(
            child: Hero(
              tag: 'home_ticket_code_${tx.id}',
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
            heroTag: 'home_ticket_status_${tx.id}',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${tx.deviceFullName} · ${tx.servicesSummary}',
            style: AppTypography.title(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.base),
          ProgressRail(currentStep: step),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TAHAP $step/5',
                style: AppTypography.label(color: AppColors.mutedInk),
              ),
              Text(
                stepLabel,
                style: AppTypography.bodyMedium(color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const DashedHairlineDivider(),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Diajukan ${AppDateFormatter.shortDate(tx.submittedAt)} · Est. $duration',
                  style: AppTypography.monoSm(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppPressable(
                minHeight: 48,
                borderRadius: AppRadius.buttonAll,
                onTap: onDetailTap,
                child: Center(
                  child: Text(
                    'Lihat detail',
                    style: AppTypography.bodySemibold(color: AppColors.primary),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
