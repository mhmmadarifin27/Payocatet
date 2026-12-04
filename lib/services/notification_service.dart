import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/utils/formatters.dart';
import '../models/notification_settings.dart';
import '../models/recurring_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_type.dart';

/// Kanal notifikasi Android terstruktur (pengguna bisa atur suara/getar per kategori).
class PayoNotificationChannels {
  PayoNotificationChannels._();

  static const String dailyId = 'payocatet_daily_reminder';
  static const String dailyName = 'Pengingat Catat Harian';
  static const String dailyDesc =
      'Pengingat harian untuk mencatat pengeluaran & pemasukan.';

  static const String recurringId = 'payocatet_recurring_due';
  static const String recurringName = 'Pengingat Transaksi Rutin';
  static const String recurringDesc =
      'Pemberitahuan H-1 sebelum tagihan atau jadwal rutin jatuh tempo.';

  static const String savingsId = 'payocatet_savings_reminder';
  static const String savingsName = 'Pengingat Target Tabungan';
  static const String savingsDesc =
      'Pengingat setor tabungan mingguan dan H-3 sebelum deadline target.';
}

/// Rentang ID notifikasi agar tiap jenis pengingat tidak saling menimpa.
class PayoNotificationIds {
  PayoNotificationIds._();

  static const int dailyReminder = 100;
  static const int savingsWeekly = 200;
  static const int testInstant = 999;
  static const int recurringBase = 1000;
  static const int savingsDeadlineBase = 2000;
}

/// Spesifikasi murni jadwal notifikasi (mudah diuji tanpa plugin native).
class ScheduledNotificationSpec {
  const ScheduledNotificationSpec({
    required this.id,
    required this.channelId,
    required this.title,
    required this.body,
    required this.scheduledAt,
    this.matchDateTimeComponents,
  });

  final int id;
  final String channelId;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final DateTimeComponents? matchDateTimeComponents;
}

/// Kalkulator murni seluruh jadwal pengingat PayoCatet.
class NotificationScheduleCalculator {
  NotificationScheduleCalculator._();

  static DateTime nextDailyOccurrence({
    required int hour,
    required int minute,
    required DateTime now,
  }) {
    final todaySlot = DateTime(now.year, now.month, now.day, hour, minute);
    if (todaySlot.isAfter(now)) {
      return todaySlot;
    }
    return todaySlot.add(const Duration(days: 1));
  }

  static DateTime nextWeeklyOccurrence({
    required int weekday,
    required int hour,
    required int minute,
    required DateTime now,
  }) {
    final normalizedDay = weekday.clamp(1, 7);
    final daysUntil = (normalizedDay - now.weekday + 7) % 7;
    var candidate = DateTime(
      now.year,
      now.month,
      now.day + daysUntil,
      hour,
      minute,
    );
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 7));
    }
    return candidate;
  }

  static List<ScheduledNotificationSpec> buildAllSpecs({
    required NotificationSettings settings,
    required List<RecurringTransaction> recurringItems,
    required Map<String, String> categoryNames,
    required List<SavingsGoalModel> savingsGoals,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final specs = <ScheduledNotificationSpec>[];

    if (settings.dailyReminderEnabled) {
      specs.add(
        ScheduledNotificationSpec(
          id: PayoNotificationIds.dailyReminder,
          channelId: PayoNotificationChannels.dailyId,
          title: 'Waktunya catat keuangan hari ini',
          body:
              'Luangkan 10 detik untuk mencatat pengeluaran harian biar saldo tetap rapi.',
          scheduledAt: nextDailyOccurrence(
            hour: settings.dailyHour,
            minute: settings.dailyMinute,
            now: current,
          ),
          matchDateTimeComponents: DateTimeComponents.time,
        ),
      );
    }

    if (settings.recurringReminderEnabled) {
      specs.addAll(
        buildRecurringSpecs(
          items: recurringItems,
          categoryNames: categoryNames,
          now: current,
        ),
      );
    }

    if (settings.savingsReminderEnabled) {
      specs.addAll(
        buildSavingsSpecs(
          goals: savingsGoals,
          weeklyDay: settings.savingsWeeklyDay,
          now: current,
        ),
      );
    }

    return specs;
  }

  static List<ScheduledNotificationSpec> buildRecurringSpecs({
    required List<RecurringTransaction> items,
    required Map<String, String> categoryNames,
    required DateTime now,
    int maxItems = 15,
  }) {
    final activeItems = items.where((item) => item.isActive).toList()
      ..sort((a, b) => a.nextRunDate.compareTo(b.nextRunDate));

    final specs = <ScheduledNotificationSpec>[];
    for (final item in activeItems) {
      if (specs.length >= maxItems) break;

      final dueDay = Formatters.stripTime(item.nextRunDate);
      final dayBefore = dueDay.subtract(const Duration(days: 1));
      DateTime fireAt = DateTime(
        dayBefore.year,
        dayBefore.month,
        dayBefore.day,
        9,
        0,
      );
      var isDueTodayFallback = false;

      if (!fireAt.isAfter(now)) {
        final onDueDay = DateTime(dueDay.year, dueDay.month, dueDay.day, 8, 0);
        if (!onDueDay.isAfter(now)) {
          continue;
        }
        fireAt = onDueDay;
        isDueTodayFallback = true;
      }

      final label = item.note.trim().isNotEmpty
          ? item.note.trim()
          : (categoryNames[item.categoryId] ?? 'Transaksi Rutin');
      final isExpense = item.type == TransactionType.expense;
      final title = isExpense
          ? (isDueTodayFallback
              ? 'Tagihan rutin jatuh tempo hari ini'
              : 'Besok ada tagihan rutin')
          : (isDueTodayFallback
              ? 'Pemasukan rutin jadwal hari ini'
              : 'Besok jadwal pemasukan rutin');
      final body = isExpense
          ? '$label • ${Formatters.rupiah(item.amount)}. Pastikan saldo siap ya!'
          : '$label • ${Formatters.rupiah(item.amount)} akan tercatat otomatis.';

      specs.add(
        ScheduledNotificationSpec(
          id: PayoNotificationIds.recurringBase + specs.length,
          channelId: PayoNotificationChannels.recurringId,
          title: title,
          body: body,
          scheduledAt: fireAt,
        ),
      );
    }
    return specs;
  }

  static List<ScheduledNotificationSpec> buildSavingsSpecs({
    required List<SavingsGoalModel> goals,
    required int weeklyDay,
    required DateTime now,
    int maxDeadlineItems = 15,
  }) {
    final specs = <ScheduledNotificationSpec>[];
    final activeGoals =
        goals.where((g) => !g.isCompleted && g.remainingAmount > 0).toList();

    // 1. Pengingat mingguan nabung (setiap hari pilihan jam 09:00)
    final weeklyBody = activeGoals.isEmpty
        ? 'Yuk sisihkan sebagian uang minggu ini ke target tabungan impianmu!'
        : 'Target "${activeGoals.first.name}" kurang ${Formatters.rupiah(activeGoals.first.remainingAmount)} lagi. Yuk setor sedikit minggu ini!';

    specs.add(
      ScheduledNotificationSpec(
        id: PayoNotificationIds.savingsWeekly,
        channelId: PayoNotificationChannels.savingsId,
        title: 'Saatnya isi celengan PayoCatet',
        body: weeklyBody,
        scheduledAt: nextWeeklyOccurrence(
          weekday: weeklyDay,
          hour: 9,
          minute: 0,
          now: now,
        ),
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      ),
    );

    // 2. Pengingat H-3 (atau fallback H-1) sebelum deadline target tabungan
    final withDeadline = activeGoals.where((g) => g.deadline != null).toList()
      ..sort((a, b) => a.deadline!.compareTo(b.deadline!));

    var count = 0;
    for (final goal in withDeadline) {
      if (count >= maxDeadlineItems) break;

      final targetDay = Formatters.stripTime(goal.deadline!);
      final threeDaysBefore = targetDay.subtract(const Duration(days: 3));
      var fireAt = DateTime(
        threeDaysBefore.year,
        threeDaysBefore.month,
        threeDaysBefore.day,
        9,
        0,
      );
      var daysBeforeLabel = '3 hari lagi';

      if (!fireAt.isAfter(now)) {
        final oneDayBefore = targetDay.subtract(const Duration(days: 1));
        final fallbackSlot = DateTime(
          oneDayBefore.year,
          oneDayBefore.month,
          oneDayBefore.day,
          9,
          0,
        );
        if (!fallbackSlot.isAfter(now)) {
          continue;
        }
        fireAt = fallbackSlot;
        daysBeforeLabel = 'besok';
      }

      specs.add(
        ScheduledNotificationSpec(
          id: PayoNotificationIds.savingsDeadlineBase + count,
          channelId: PayoNotificationChannels.savingsId,
          title: 'Deadline target "${goal.name}" makin dekat',
          body:
              'Tinggal $daysBeforeLabel, kurang ${Formatters.rupiah(goal.remainingAmount)} lagi untuk tercapai 100%!',
          scheduledAt: fireAt,
        ),
      );
      count++;
    }

    return specs;
  }
}

/// Kontrak layanan notifikasi agar mudah di-mock saat testing.
abstract class AppNotificationService {
  Future<void> initialize();
  Future<bool> areNotificationsEnabled();
  Future<bool> requestPermission();
  Future<bool> openSystemNotificationSettings();
  Future<void> showTestNotification();
  Future<int> syncSchedules({
    required NotificationSettings settings,
    required List<RecurringTransaction> recurringItems,
    required Map<String, String> categoryNames,
    required List<SavingsGoalModel> savingsGoals,
  });
}

/// Implementasi lokal menggunakan `flutter_local_notifications` (100% tanpa server).
class LocalNotificationService implements AppNotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  bool get _isMobileSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  @override
  Future<void> initialize() async {
    if (_initialized || !_isMobileSupported) return;
    try {
      await _configureLocalTimezone();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
          macOS: darwinInit,
        ),
      );
      _initialized = true;
    } catch (_) {
      // Abaikan secara aman jika platform/channel belum tersedia
    }
  }

  Future<void> _configureLocalTimezone() async {
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
    }
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    if (!_isMobileSupported) return true;
    await initialize();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await androidPlugin?.areNotificationsEnabled() ?? true;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_isMobileSupported) return true;
    await initialize();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidPlugin?.requestNotificationsPermission();
        if (granted != null) return granted;
        return await androidPlugin?.areNotificationsEnabled() ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return await iosPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final macPlugin = _plugin.resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>();
        return await macPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openSystemNotificationSettings() async {
    if (!_isMobileSupported) return false;
    await initialize();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await androidPlugin?.openAppNotificationSettings() ?? false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  NotificationDetails _detailsForChannel(String channelId) {
    final (name, desc) = switch (channelId) {
      PayoNotificationChannels.recurringId => (
          PayoNotificationChannels.recurringName,
          PayoNotificationChannels.recurringDesc,
        ),
      PayoNotificationChannels.savingsId => (
          PayoNotificationChannels.savingsName,
          PayoNotificationChannels.savingsDesc,
        ),
      _ => (
          PayoNotificationChannels.dailyName,
          PayoNotificationChannels.dailyDesc,
        ),
    };

    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        name,
        channelDescription: desc,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  @override
  Future<void> showTestNotification() async {
    if (!_isMobileSupported) return;
    await initialize();
    await _plugin.show(
      id: PayoNotificationIds.testInstant,
      title: 'Notifikasi PayoCatet Aktif!',
      body:
          'Sip! Pengingat harian, transaksi rutin, dan tabungan siap membantu kamu.',
      notificationDetails:
          _detailsForChannel(PayoNotificationChannels.dailyId),
    );
  }

  @override
  Future<int> syncSchedules({
    required NotificationSettings settings,
    required List<RecurringTransaction> recurringItems,
    required Map<String, String> categoryNames,
    required List<SavingsGoalModel> savingsGoals,
  }) async {
    final specs = NotificationScheduleCalculator.buildAllSpecs(
      settings: settings,
      recurringItems: recurringItems,
      categoryNames: categoryNames,
      savingsGoals: savingsGoals,
    );

    if (!_isMobileSupported) return specs.length;
    await initialize();

    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {
      try {
        await _plugin.cancelAll();
      } catch (_) {}
    }

    if (specs.isEmpty) return 0;

    var scheduledCount = 0;
    for (final spec in specs) {
      try {
        final tzDate = tz.TZDateTime(
          tz.local,
          spec.scheduledAt.year,
          spec.scheduledAt.month,
          spec.scheduledAt.day,
          spec.scheduledAt.hour,
          spec.scheduledAt.minute,
        );

        await _plugin.zonedSchedule(
          id: spec.id,
          title: spec.title,
          body: spec.body,
          scheduledDate: tzDate,
          notificationDetails: _detailsForChannel(spec.channelId),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: spec.matchDateTimeComponents,
        );
        scheduledCount++;
      } catch (_) {
        // Lanjut ke jadwal berikutnya jika satu entri gagal
      }
    }

    return scheduledCount;
  }
}

/// Implementasi in-memory ringan untuk pengujian otomatis tanpa plugin native.
class NoopNotificationService implements AppNotificationService {
  NoopNotificationService({this.permissionGranted = true});

  bool permissionGranted;
  int testNotificationCount = 0;
  List<ScheduledNotificationSpec> lastScheduled = const [];

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> areNotificationsEnabled() async => permissionGranted;

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<bool> openSystemNotificationSettings() async => true;

  @override
  Future<void> showTestNotification() async {
    testNotificationCount++;
  }

  @override
  Future<int> syncSchedules({
    required NotificationSettings settings,
    required List<RecurringTransaction> recurringItems,
    required Map<String, String> categoryNames,
    required List<SavingsGoalModel> savingsGoals,
  }) async {
    lastScheduled = NotificationScheduleCalculator.buildAllSpecs(
      settings: settings,
      recurringItems: recurringItems,
      categoryNames: categoryNames,
      savingsGoals: savingsGoals,
    );
    return lastScheduled.length;
  }
}
