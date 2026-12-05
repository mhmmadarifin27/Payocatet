import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../models/app_notification_item.dart';
import '../providers/notification_provider.dart';
import '../widgets/transaction_form_sheet.dart';
import 'notification_settings_screen.dart';
import 'recurring_screen.dart';
import 'savings_screen.dart';

/// Halaman daftar notifikasi nyata PayoCatet (dibangun langsung dari data akun).
class NotificationsInboxScreen extends StatelessWidget {
  const NotificationsInboxScreen({
    super.key,
    this.onOpenActivity,
  });

  final VoidCallback? onOpenActivity;

  Future<void> _handleItemTap(
    BuildContext context,
    NotificationProvider provider,
    AppNotificationItem item,
  ) async {
    provider.markAsRead(item.id);
    switch (item.kind) {
      case AppNotificationKind.permissionWarning:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const NotificationSettingsScreen(),
          ),
        );
      case AppNotificationKind.recurringDue:
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const RecurringScreen()),
        );
      case AppNotificationKind.recurringAutoLogged:
        Navigator.of(context).pop();
        onOpenActivity?.call();
      case AppNotificationKind.savingsDeadline:
      case AppNotificationKind.savingsCompleted:
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SavingsScreen()),
        );
      case AppNotificationKind.dailyReminder:
        await showTransactionFormSheet(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accent = context.accent;
    final notifications = context.watch<NotificationProvider>();
    final items = notifications.inboxItems;
    final unreadCount = notifications.unreadCount;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Notifikasi'),
        centerTitle: true,
        actions: [
          if (unreadCount > 0)
            IconButton(
              key: const ValueKey('notif_mark_all_read_button'),
              tooltip: 'Tandai semua dibaca',
              onPressed: notifications.markAllAsRead,
              icon: const Icon(Icons.done_all_rounded),
            ),
          IconButton(
            tooltip: 'Pengaturan Notifikasi',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const NotificationSettingsScreen(),
              ),
            ),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: isDark
                            ? accent.primary.withValues(alpha: 0.16)
                            : accent.soft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.notifications_none_rounded,
                        size: 34,
                        color: accent.adaptiveAccent(isDark),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Belum ada notifikasi',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Semua catatan hari ini, jadwal rutin, dan target tabunganmu dalam kondisi aman.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const NotificationSettingsScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: const Text('Atur Pengingat'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                return _NotificationInboxCard(
                  item: item,
                  onTap: () => _handleItemTap(context, notifications, item),
                );
              },
            ),
    );
  }
}

class _NotificationInboxCard extends StatelessWidget {
  const _NotificationInboxCard({
    required this.item,
    required this.onTap,
  });

  final AppNotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accent = context.accent;

    final (IconData icon, Color badgeBg, Color iconColor) = switch (item.kind) {
      AppNotificationKind.permissionWarning => (
          Icons.notifications_off_outlined,
          colorScheme.errorContainer.withValues(alpha: 0.8),
          colorScheme.error,
        ),
      AppNotificationKind.recurringDue => (
          Icons.event_repeat_rounded,
          const Color(0xFFFFEDD5),
          const Color(0xFFEA580C),
        ),
      AppNotificationKind.recurringAutoLogged => (
          Icons.autorenew_rounded,
          isDark ? accent.primary.withValues(alpha: 0.22) : accent.soft,
          accent.adaptiveAccent(isDark),
        ),
      AppNotificationKind.savingsDeadline => (
          Icons.savings_outlined,
          const Color(0xFFFEF3C7),
          const Color(0xFFD97706),
        ),
      AppNotificationKind.savingsCompleted => (
          Icons.emoji_events_rounded,
          const Color(0xFFD1FAE5),
          AppColors.income,
        ),
      AppNotificationKind.dailyReminder => (
          Icons.edit_note_rounded,
          isDark ? accent.primary.withValues(alpha: 0.22) : accent.soft,
          accent.adaptiveAccent(isDark),
        ),
    };

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: item.isRead
              ? colorScheme.outlineVariant.withValues(alpha: 0.65)
              : accent.adaptiveSolid(isDark).withValues(alpha: 0.75),
          width: item.isRead ? 1 : 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, size: 22, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (!item.isRead) ...[
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: accent.adaptiveSolid(isDark),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              item.title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: item.isRead
                                    ? FontWeight.w700
                                    : FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              item.timeLabel,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.body,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.38,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            item.actionLabel,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: accent.adaptiveAccent(isDark),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: accent.adaptiveAccent(isDark),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
