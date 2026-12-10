import 'package:flutter/material.dart';

import '../../core/motion/app_motion.dart';
import '../../core/motion/pressable.dart';
import '../../core/motion/swap_switcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/app_filter_chip.dart';
import '../../core/widgets/offline_banner.dart';
import '../../models/notification_model.dart';
import '../../models/user_model.dart';
import '../../state/repairhub_store.dart';
import '../admin/admin_ticket_detail_screen.dart';
import '../customer/service_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.store,
  });

  final RepairHubStore store;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _unreadOnly = false;

  void _openNotification(AppNotification item) {
    widget.store.markNotificationRead(item.id);
    if (item.transactionId == null) return;

    final tx = widget.store.transactionById(item.transactionId!);
    if (tx == null) return;

    if (widget.store.currentUser.role == UserRole.admin) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AdminTicketDetailScreen(
            store: widget.store,
            transactionId: tx.id,
          ),
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ServiceDetailScreen(
            store: widget.store,
            transactionId: tx.id,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (BuildContext context, _) {
        final List<AppNotification> items =
            widget.store.notificationsForCurrentRole(unreadOnly: _unreadOnly);
        final int unreadCount = widget.store.unreadNotificationsCount;
        final DateTime todayRef = DateTime(2026, 12, 3);

        final List<AppNotification> todayItems = items
            .where((n) =>
                n.createdAt.year == todayRef.year &&
                n.createdAt.month == todayRef.month &&
                n.createdAt.day == todayRef.day)
            .toList(growable: false);
        final List<AppNotification> olderItems = items
            .where((n) => !todayItems.contains(n))
            .toList(growable: false);

        return Scaffold(
          backgroundColor: AppColors.paper,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // AppBar with back arrow, title, and "Tandai semua dibaca"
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
                        child: Text(
                          'Notifikasi',
                          style: AppTypography.title(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (unreadCount > 0)
                        AppPressable(
                          minHeight: 48,
                          borderRadius: AppRadius.buttonAll,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          onTap: widget.store.markAllNotificationsRead,
                          child: Center(
                            child: Text(
                              'Tandai semua dibaca',
                              style: AppTypography.bodySemibold(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // Filter chips: Semua | Belum dibaca
                Padding(
                  padding: AppSpacing.screenPadding,
                  child: Row(
                    children: [
                      AppFilterChip(
                        label: 'Semua',
                        selected: !_unreadOnly,
                        onTap: () => setState(() => _unreadOnly = false),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AppFilterChip(
                        label: 'Belum dibaca',
                        selected: _unreadOnly,
                        onTap: () => setState(() => _unreadOnly = true),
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

                // List or Empty State
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    onRefresh: () async {
                      await widget.store.refreshAll();
                    },
                    child: SwapSwitcher(
                      alignment: Alignment.topCenter,
                      child: items.isEmpty
                          ? ListView(
                              key: const ValueKey<String>('empty'),
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                _EmptyNotifications(
                                  unreadFilterActive: _unreadOnly,
                                ),
                              ],
                            )
                          : ListView(
                              key: ValueKey<String>('list_$_unreadOnly'),
                              physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.screen,
                              0,
                              AppSpacing.screen,
                              AppSpacing.xl,
                            ),
                            children: [
                              if (todayItems.isNotEmpty) ...[
                                Text(
                                  'HARI INI',
                                  style: AppTypography.label(
                                      color: AppColors.mutedInk),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                ...todayItems.map(
                                  (item) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: _NotificationRow(
                                      item: item,
                                      timestampLabel:
                                          AppDateFormatter.timeOnly(
                                        item.createdAt,
                                      ),
                                      onTap: () => _openNotification(item),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.base),
                              ],
                              if (olderItems.isNotEmpty) ...[
                                Text(
                                  'KEMARIN',
                                  style: AppTypography.label(
                                      color: AppColors.mutedInk),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                ...olderItems.map(
                                  (item) => Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: _NotificationRow(
                                      item: item,
                                      timestampLabel:
                                          AppDateFormatter.shortDateTime(
                                        item.createdAt,
                                      ),
                                      onTap: () => _openNotification(item),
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
          ),
        );
      },
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.item,
    required this.timestampLabel,
    required this.onTap,
  });

  final AppNotification item;
  final String timestampLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final status = item.transactionStatus;
    final Color iconBg = status?.backgroundColor ?? AppColors.tintTeal;
    final Color iconFg = status?.textColor ?? AppColors.primary;
    final IconData icon = status?.iconData ?? Icons.notifications_rounded;
    final bool unread = !item.isRead;

    return AppPressable(
      onTap: onTap,
      borderRadius: AppRadius.cardAll,
      child: AnimatedContainer(
        duration: motion.stateChange,
        curve: motion.stateChangeCurve,
        padding: const EdgeInsets.all(AppSpacing.base),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.cardAll,
          border: Border.all(color: AppColors.hairline, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: AppRadius.buttonAll,
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 24, color: iconFg),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SwapSwitcher(
                        child: unread
                            ? Padding(
                                key: const ValueKey<bool>(true),
                                padding: const EdgeInsets.only(
                                  right: AppSpacing.xs,
                                ),
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(
                                key: ValueKey<bool>(false),
                              ),
                      ),
                      Expanded(
                        child: Text(
                          item.title,
                          style: unread
                              ? AppTypography.bodySemibold()
                              : AppTypography.bodyMedium(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    item.message,
                    style: AppTypography.body(color: AppColors.mutedInk),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    timestampLabel,
                    style: AppTypography.monoSm(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Completely static empty state (`notifications_none` icon does not animate).
class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications({
    required this.unreadFilterActive,
  });

  final bool unreadFilterActive;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screen,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.tintTeal,
              borderRadius: AppRadius.buttonAll,
              border: Border.all(color: AppColors.hairline, width: 1),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 24,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.base),
          Text(
            unreadFilterActive
                ? 'Semua notifikasi sudah dibaca.'
                : 'Belum ada kabar. Notifikasi servismu muncul di sini.',
            style: AppTypography.body(color: AppColors.mutedInk),
          ),
        ],
      ),
    );
  }
}
