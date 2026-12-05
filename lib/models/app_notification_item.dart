import '../core/utils/formatters.dart';
import 'notification_settings.dart';
import 'recurring_model.dart';
import 'savings_goal_model.dart';
import 'transaction_model.dart';
import 'transaction_type.dart';

enum AppNotificationKind {
  permissionWarning,
  recurringDue,
  recurringAutoLogged,
  savingsDeadline,
  savingsCompleted,
  dailyReminder,
}

/// Item notifikasi nyata (100% diturunkan dari data akun pengguna, tanpa data fiktif).
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.actionLabel,
    required this.timestamp,
    this.isRead = false,
  });

  final String id;
  final AppNotificationKind kind;
  final String title;
  final String body;
  final String timeLabel;
  final String actionLabel;
  final DateTime timestamp;
  final bool isRead;

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      kind: kind,
      title: title,
      body: body,
      timeLabel: timeLabel,
      actionLabel: actionLabel,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
    );
  }
}

/// Pembangun daftar notifikasi nyata dari data transaksi, rutin, tabungan, & izin HP.
class RealNotificationBuilder {
  RealNotificationBuilder._();

  static List<AppNotificationItem> build({
    required bool hasFinanceInitialized,
    required bool permissionGranted,
    required NotificationSettings settings,
    required List<TransactionModel> todayTransactions,
    required List<TransactionModel> monthTransactions,
    required List<RecurringTransaction> recurringItems,
    required Map<String, String> categoryNames,
    required List<SavingsGoalModel> savingsGoals,
    required Set<String> readIds,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final today = Formatters.stripTime(current);
    final items = <AppNotificationItem>[];

    // 1. Peringatan nyata jika pengingat sudah dinyalakan tetapi izin OS belum diberikan
    if (!permissionGranted && settings.anyEnabled) {
      const id = 'permission_warning';
      items.add(
        AppNotificationItem(
          id: id,
          kind: AppNotificationKind.permissionWarning,
          title: 'Izin notifikasi HP belum aktif',
          body:
              'Pengingat sudah dinyalakan, tetapi izin notifikasi di HP masih mati. Ketuk untuk mengaktifkan.',
          timeLabel: 'Perlu izin',
          actionLabel: 'Atur Notifikasi',
          timestamp: current,
          isRead: readIds.contains(id),
        ),
      );
    }

    // 2. Jadwal transaksi rutin aktif yang jatuh tempo hari ini / lewat / dalam 3 hari ke depan
    final activeRecurring = recurringItems.where((r) => r.isActive).toList()
      ..sort((a, b) => a.nextRunDate.compareTo(b.nextRunDate));

    for (final item in activeRecurring) {
      final dueDay = Formatters.stripTime(item.nextRunDate);
      final daysUntil = dueDay.difference(today).inDays;
      if (daysUntil > 3) continue;

      final label = item.note.trim().isNotEmpty
          ? item.note.trim()
          : (categoryNames[item.categoryId] ?? 'Transaksi Rutin');
      final isExpense = item.type == TransactionType.expense;
      final id = 'recurring_due_${item.id}_${Formatters.dateOnly(dueDay)}';

      final timeLabel = switch (daysUntil) {
        < 0 => 'Terlewat',
        0 => 'Hari ini',
        1 => 'Besok',
        _ => '$daysUntil hari lagi',
      };
      final title = isExpense
          ? (daysUntil <= 0
              ? 'Tagihan rutin jatuh tempo hari ini'
              : 'Tagihan rutin segera jatuh tempo')
          : (daysUntil <= 0
              ? 'Jadwal pemasukan rutin hari ini'
              : 'Jadwal pemasukan rutin mendekat');

      items.add(
        AppNotificationItem(
          id: id,
          kind: AppNotificationKind.recurringDue,
          title: title,
          body:
              '$label • ${Formatters.rupiah(item.amount)} (${Formatters.shortDateId(dueDay)}).',
          timeLabel: timeLabel,
          actionLabel: 'Lihat Rutin',
          timestamp: dueDay,
          isRead: readIds.contains(id),
        ),
      );
    }

    // 3. Transaksi rutin yang benar-benar otomatis tercatat dalam 7 hari terakhir
    final sevenDaysAgo = today.subtract(const Duration(days: 7));
    final recentAutoRecurring = monthTransactions
        .where(
          (tx) =>
              tx.isFromRecurring &&
              !Formatters.stripTime(tx.date).isBefore(sevenDaysAgo),
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    for (final tx in recentAutoRecurring.take(5)) {
      final label = tx.note.trim().isNotEmpty
          ? tx.note.trim()
          : (categoryNames[tx.categoryId] ?? 'Transaksi Rutin');
      final id = 'recurring_logged_${tx.id}';
      final txDay = Formatters.stripTime(tx.date);
      final diffDays = today.difference(txDay).inDays;
      final timeLabel = diffDays == 0
          ? 'Hari ini'
          : (diffDays == 1 ? 'Kemarin' : Formatters.shortDateId(txDay));

      items.add(
        AppNotificationItem(
          id: id,
          kind: AppNotificationKind.recurringAutoLogged,
          title: 'Transaksi rutin tercatat otomatis',
          body:
              '$label • ${Formatters.rupiah(tx.amount)} telah dicatat ke riwayat aktivitas.',
          timeLabel: timeLabel,
          actionLabel: 'Lihat Aktivitas',
          timestamp: tx.date,
          isRead: readIds.contains(id),
        ),
      );
    }

    // 4. Target Tabungan nyata: tercapai 100% atau mendekati deadline (<= 7 hari)
    for (final goal in savingsGoals) {
      if (goal.isCompleted ||
          (goal.targetAmount > 0 && goal.currentAmount >= goal.targetAmount)) {
        final id = 'savings_completed_${goal.id}';
        items.add(
          AppNotificationItem(
            id: id,
            kind: AppNotificationKind.savingsCompleted,
            title: 'Target "${goal.name}" tercapai 100%!',
            body:
                'Terkumpul ${Formatters.rupiah(goal.currentAmount)} dari target ${Formatters.rupiah(goal.targetAmount)}.',
            timeLabel: 'Tercapai',
            actionLabel: 'Buka Tabungan',
            timestamp: goal.updatedAt ?? current,
            isRead: readIds.contains(id),
          ),
        );
        continue;
      }

      if (goal.deadline != null && goal.remainingAmount > 0) {
        final daysLeft = goal.daysRemaining(referenceNow: current);
        if (daysLeft != null && daysLeft <= 7) {
          final id =
              'savings_deadline_${goal.id}_${Formatters.dateOnly(goal.deadline!)}';
          final timeLabel = daysLeft < 0
              ? 'Lewat ${-daysLeft} hari'
              : (daysLeft == 0 ? 'Hari ini' : '$daysLeft hari lagi');
          items.add(
            AppNotificationItem(
              id: id,
              kind: AppNotificationKind.savingsDeadline,
              title: daysLeft < 0
                  ? 'Deadline target "${goal.name}" terlewati'
                  : 'Deadline target "${goal.name}" makin dekat',
              body:
                  'Kurang ${Formatters.rupiah(goal.remainingAmount)} lagi untuk tercapai 100%.',
              timeLabel: timeLabel,
              actionLabel: 'Setor Tabungan',
              timestamp: goal.deadline!,
              isRead: readIds.contains(id),
            ),
          );
        }
      }
    }

    // 5. Pengingat nyata jika hari ini memang belum ada 1 transaksi pun tercatat
    if (hasFinanceInitialized && todayTransactions.isEmpty) {
      final id = 'today_empty_${Formatters.dateOnly(today)}';
      items.add(
        AppNotificationItem(
          id: id,
          kind: AppNotificationKind.dailyReminder,
          title: 'Belum ada transaksi tercatat hari ini',
          body:
              'Yuk catat pengeluaran atau pemasukan hari ini supaya saldo dan statistik tetap akurat.',
          timeLabel: 'Hari ini',
          actionLabel: 'Catat Sekarang',
          timestamp: today,
          isRead: readIds.contains(id),
        ),
      );
    }

    return items;
  }
}
