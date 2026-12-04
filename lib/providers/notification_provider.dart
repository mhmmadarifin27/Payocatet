import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/category_model.dart';
import '../models/notification_settings.dart';
import '../models/recurring_model.dart';
import '../models/savings_goal_model.dart';
import '../services/notification_service.dart';

/// Mengelola preferensi, izin, dan sinkronisasi jadwal notifikasi lokal PayoCatet.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({
    AppNotificationService? service,
  }) : _service = service ?? LocalNotificationService() {
    _loadAndInitialize();
  }

  static const _prefsKey = 'payocatet_notification_settings_v1';

  final AppNotificationService _service;

  NotificationSettings _settings = const NotificationSettings();
  bool _permissionGranted = true;
  bool _isLoaded = false;
  bool _isSyncing = false;
  int _scheduledCount = 0;
  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  List<RecurringTransaction> _recurringItems = const [];
  Map<String, String> _categoryNames = const {};
  List<SavingsGoalModel> _savingsGoals = const [];
  String _lastFinanceSignature = '';

  NotificationSettings get settings => _settings;
  bool get permissionGranted => _permissionGranted;
  bool get isLoaded => _isLoaded;
  bool get isSyncing => _isSyncing;
  int get scheduledCount => _scheduledCount;

  Future<void> _loadAndInitialize() async {
    await _service.initialize();
    if (_disposed) return;
    _permissionGranted = await _service.areNotificationsEnabled();
    if (_disposed) return;
    _isLoaded = true;
    _safeNotify();

    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.trim().isNotEmpty) {
        _settings = NotificationSettings.fromJsonString(raw);
        _safeNotify();
      }
    } catch (_) {
      // Gunakan default jika SharedPreferences belum siap
    }

    if (_settings.anyEnabled && _permissionGranted) {
      await _reschedule();
    }
  }

  Future<void> refreshPermissionStatus() async {
    final enabled = await _service.areNotificationsEnabled();
    if (_disposed || enabled == _permissionGranted) return;
    _permissionGranted = enabled;
    _safeNotify();
    if (enabled && _settings.anyEnabled) {
      await _reschedule();
    }
  }

  Future<bool> requestPermission() async {
    final granted = await _service.requestPermission();
    if (_disposed) return granted;
    _permissionGranted = granted;
    _safeNotify();
    if (granted && _settings.anyEnabled) {
      await _reschedule();
    }
    return granted;
  }

  Future<bool> openSystemSettings() => _service.openSystemNotificationSettings();

  Future<bool> setDailyReminderEnabled(bool enabled) async {
    if (enabled && !await _ensurePermission()) return false;
    return _updateSettings(_settings.copyWith(dailyReminderEnabled: enabled));
  }

  Future<void> setDailyTime({required int hour, required int minute}) async {
    await _updateSettings(
      _settings.copyWith(dailyHour: hour, dailyMinute: minute),
    );
  }

  Future<bool> setRecurringReminderEnabled(bool enabled) async {
    if (enabled && !await _ensurePermission()) return false;
    return _updateSettings(
      _settings.copyWith(recurringReminderEnabled: enabled),
    );
  }

  Future<bool> setSavingsReminderEnabled(bool enabled) async {
    if (enabled && !await _ensurePermission()) return false;
    return _updateSettings(
      _settings.copyWith(savingsReminderEnabled: enabled),
    );
  }

  Future<void> setSavingsWeeklyDay(int weekday) async {
    await _updateSettings(_settings.copyWith(savingsWeeklyDay: weekday));
  }

  Future<bool> sendTestNotification() async {
    if (!await _ensurePermission()) return false;
    await _service.showTestNotification();
    return true;
  }

  /// Dipanggil otomatis oleh ProxyProvider saat data Transaksi Rutin / Tabungan berubah.
  void syncFinanceData({
    required List<RecurringTransaction> recurringItems,
    required List<CategoryModel> categories,
    required List<SavingsGoalModel> savingsGoals,
  }) {
    final nextCatNames = <String, String>{
      for (final cat in categories) cat.id: cat.name,
    };
    final signature = _computeFinanceSignature(
      recurringItems: recurringItems,
      categoryNames: nextCatNames,
      savingsGoals: savingsGoals,
    );

    _recurringItems = recurringItems;
    _categoryNames = nextCatNames;
    _savingsGoals = savingsGoals;

    if (signature == _lastFinanceSignature) return;
    _lastFinanceSignature = signature;

    if (_isLoaded &&
        _permissionGranted &&
        (_settings.recurringReminderEnabled ||
            _settings.savingsReminderEnabled)) {
      _reschedule();
    }
  }

  Future<bool> _ensurePermission() async {
    final alreadyEnabled = await _service.areNotificationsEnabled();
    if (_disposed) return false;
    if (alreadyEnabled) {
      if (!_permissionGranted) {
        _permissionGranted = true;
        _safeNotify();
      }
      return true;
    }
    final granted = await _service.requestPermission();
    if (_disposed) return false;
    _permissionGranted = granted;
    _safeNotify();
    return granted;
  }

  Future<bool> _updateSettings(NotificationSettings next) async {
    _settings = next;
    _safeNotify();
    await _reschedule();
    if (_disposed) return true;
    await _persistSettings(next);
    return true;
  }

  Future<void> _persistSettings(NotificationSettings value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, value.toJsonString());
    } catch (_) {}
  }

  Future<void> _reschedule() async {
    _isSyncing = true;
    try {
      _scheduledCount = await _service.syncSchedules(
        settings: _settings,
        recurringItems: _recurringItems,
        categoryNames: _categoryNames,
        savingsGoals: _savingsGoals,
      );
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  String _computeFinanceSignature({
    required List<RecurringTransaction> recurringItems,
    required Map<String, String> categoryNames,
    required List<SavingsGoalModel> savingsGoals,
  }) {
    final buf = StringBuffer();
    for (final r in recurringItems) {
      if (!r.isActive) continue;
      buf
        ..write('R:')
        ..write(r.id)
        ..write('|')
        ..write(r.nextRunDate.toIso8601String())
        ..write('|')
        ..write(r.amount)
        ..write('|')
        ..write(r.note)
        ..write('|')
        ..write(categoryNames[r.categoryId] ?? '')
        ..write(';');
    }
    for (final g in savingsGoals) {
      if (g.isCompleted) continue;
      buf
        ..write('S:')
        ..write(g.id)
        ..write('|')
        ..write(g.name)
        ..write('|')
        ..write(g.remainingAmount)
        ..write('|')
        ..write(g.deadline?.toIso8601String() ?? '')
        ..write(';');
    }
    return buf.toString();
  }
}
