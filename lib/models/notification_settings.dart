import 'dart:convert';

/// Preferensi fitur notifikasi & pengingat lokal PayoCatet.
class NotificationSettings {
  const NotificationSettings({
    this.dailyReminderEnabled = false,
    this.dailyHour = 20,
    this.dailyMinute = 0,
    this.recurringReminderEnabled = false,
    this.savingsReminderEnabled = false,
    this.savingsWeeklyDay = DateTime.sunday,
  });

  final bool dailyReminderEnabled;
  final int dailyHour;
  final int dailyMinute;
  final bool recurringReminderEnabled;
  final bool savingsReminderEnabled;

  /// Hari pengingat mingguan tabungan (`DateTime.monday` = 1 .. `DateTime.sunday` = 7).
  final int savingsWeeklyDay;

  bool get anyEnabled =>
      dailyReminderEnabled ||
      recurringReminderEnabled ||
      savingsReminderEnabled;

  int get activeFeatureCount =>
      (dailyReminderEnabled ? 1 : 0) +
      (recurringReminderEnabled ? 1 : 0) +
      (savingsReminderEnabled ? 1 : 0);

  String get formattedDailyTime =>
      '${dailyHour.toString().padLeft(2, '0')}:${dailyMinute.toString().padLeft(2, '0')}';

  String get savingsWeeklyDayLabel => switch (savingsWeeklyDay) {
        DateTime.monday => 'Senin',
        DateTime.tuesday => 'Selasa',
        DateTime.wednesday => 'Rabu',
        DateTime.thursday => 'Kamis',
        DateTime.friday => 'Jumat',
        DateTime.saturday => 'Sabtu',
        _ => 'Minggu',
      };

  /// Ringkasan singkat untuk baris menu di halaman Profil.
  String get summaryLabel {
    if (!anyEnabled) return 'Nonaktif';
    if (dailyReminderEnabled) {
      final extra = activeFeatureCount - 1;
      if (extra > 0) {
        return 'Aktif • $formattedDailyTime (+$extra)';
      }
      return 'Aktif • Harian $formattedDailyTime';
    }
    if (recurringReminderEnabled && savingsReminderEnabled) {
      return 'Aktif • Rutin & Tabungan';
    }
    if (recurringReminderEnabled) {
      return 'Aktif • Transaksi Rutin';
    }
    return 'Aktif • Target Tabungan';
  }

  NotificationSettings copyWith({
    bool? dailyReminderEnabled,
    int? dailyHour,
    int? dailyMinute,
    bool? recurringReminderEnabled,
    bool? savingsReminderEnabled,
    int? savingsWeeklyDay,
  }) {
    return NotificationSettings(
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyHour: (dailyHour ?? this.dailyHour).clamp(0, 23),
      dailyMinute: (dailyMinute ?? this.dailyMinute).clamp(0, 59),
      recurringReminderEnabled:
          recurringReminderEnabled ?? this.recurringReminderEnabled,
      savingsReminderEnabled:
          savingsReminderEnabled ?? this.savingsReminderEnabled,
      savingsWeeklyDay:
          (savingsWeeklyDay ?? this.savingsWeeklyDay).clamp(1, 7),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'daily_reminder_enabled': dailyReminderEnabled,
      'daily_hour': dailyHour,
      'daily_minute': dailyMinute,
      'recurring_reminder_enabled': recurringReminderEnabled,
      'savings_reminder_enabled': savingsReminderEnabled,
      'savings_weekly_day': savingsWeeklyDay,
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      dailyReminderEnabled: json['daily_reminder_enabled'] as bool? ?? false,
      dailyHour: ((json['daily_hour'] as num?)?.toInt() ?? 20).clamp(0, 23),
      dailyMinute: ((json['daily_minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      recurringReminderEnabled:
          json['recurring_reminder_enabled'] as bool? ?? false,
      savingsReminderEnabled:
          json['savings_reminder_enabled'] as bool? ?? false,
      savingsWeeklyDay:
          ((json['savings_weekly_day'] as num?)?.toInt() ?? DateTime.sunday)
              .clamp(1, 7),
    );
  }

  factory NotificationSettings.fromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const NotificationSettings();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return NotificationSettings.fromJson(decoded);
      }
    } catch (_) {
      // Gunakan default jika data tersimpan tidak valid
    }
    return const NotificationSettings();
  }
}
