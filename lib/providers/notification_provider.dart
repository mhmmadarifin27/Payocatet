import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification_item.dart';
import '../models/category_model.dart';
import '../models/notification_settings.dart';
import '../models/recurring_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../services/notification_service.dart';

/// Mengelola preferensi, izin, dan sinkronisasi jadwal notifikasi lokal PayoCatet.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider({
    AppNotificationService? service,
  }) : _service = service ?? LocalNotificationService() {
    _loadAndInitialize();
  }

  static const _prefsKey = 'payocatet_notification_settings_v1';
  static const _readIdsPrefsKey = 'payocatet_read_notification_ids_v1';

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

  bool _hasFinanceInitialized = false;
  List<TransactionModel> _todayTransactions = const [];
  List<TransactionModel> _monthTransactions = const [];
  List<RecurringTransaction> _recurringItems = const [];
  Map<String, String> _categoryNames = const {};
  List<SavingsGoalModel> _savingsGoals = const [];
  String _lastFinanceSignature = '';
  String _lastScheduleSignature = '';

  final Set<String> _readIds = <String>{};
  List<AppNotificationItem> _inboxItems = const [];

  NotificationSettings get settings => _settings;
  bool get permissionGranted => _permissionGranted;
  bool get isLoaded => _isLoaded;
  bool get isSyncing => _isSyncing;
  int get scheduledCount => _scheduledCount;
  List<AppNotificationItem> get inboxItems => List.unmodifiable(_inboxItems);
  int get unreadCount => _inboxItems.where((n) => !n.isRead).length;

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
      }
      final savedReadIds = prefs.getStringList(_readIdsPrefsKey);
      if (savedReadIds != null) {
        _readIds
          ..clear()
          ..addAll(savedReadIds);
      }
      _rebuildInbox();
      _safeNotify();
    } catch (_) {
      // Gunakan default jika SharedPreferences belum siap
    }

    if (_settings.anyEnabled && _permissionGranted) {
      await _reschedule();
    }
  }

  void markAsRead(String notificationId) {
    if (_readIds.contains(notificationId)) return;
    _readIds.add(notificationId);
    _rebuildInbox();
    _safeNotify();
    _persistReadIds();
  }

  void markAllAsRead() {
    var changed = false;
    for (final item in _inboxItems) {
      if (_readIds.add(item.id)) {
        changed = true;
      }
    }
    if (!changed) return;
    _rebuildInbox();
    _safeNotify();
    _persistReadIds();
  }

  Future<void> _persistReadIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = _readIds.toList(growable: false);
      final trimmed =
          list.length > 120 ? list.sublist(list.length - 120) : list;
      await prefs.setStringList(_readIdsPrefsKey, trimmed);
    } catch (_) {}
  }

  void _rebuildInbox() {
    _inboxItems = RealNotificationBuilder.build(
      hasFinanceInitialized: _hasFinanceInitialized,
      permissionGranted: _permissionGranted,
      settings: _settings,
      todayTransactions: _todayTransactions,
      monthTransactions: _monthTransactions,
      recurringItems: _recurringItems,
      categoryNames: _categoryNames,
      savingsGoals: _savingsGoals,
      readIds: _readIds,
    );
  }

  Future<void> refreshPermissionStatus() async {
    final enabled = await _service.areNotificationsEnabled();
    if (_disposed || enabled == _permissionGranted) return;
    _permissionGranted = enabled;
    _rebuildInbox();
    _safeNotify();
    if (enabled && _settings.anyEnabled) {
      await _reschedule();
    }
  }

  Future<bool> requestPermission() async {
    final granted = await _service.requestPermission();
    if (_disposed) return granted;
    _permissionGranted = granted;
    _rebuildInbox();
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

  /// Dipanggil otomatis oleh ProxyProvider saat data Transaksi / Rutin / Tabungan berubah.
  void syncFinanceData({
    required bool hasInitialized,
    required List<TransactionModel> todayTransactions,
    required List<TransactionModel> monthTransactions,
    required List<RecurringTransaction> recurringItems,
    required List<CategoryModel> categories,
    required List<SavingsGoalModel> savingsGoals,
  }) {
    final nextCatNames = <String, String>{
      for (final cat in categories) cat.id: cat.name,
    };
    final scheduleSig = _computeScheduleSignature(
      recurringItems: recurringItems,
      categoryNames: nextCatNames,
      savingsGoals: savingsGoals,
    );
    final inboxSig =
        '$hasInitialized|T:${todayTransactions.length}|M:${monthTransactions.where((t) => t.isFromRecurring).map((t) => t.id).join(",")}|$scheduleSig';

    _hasFinanceInitialized = hasInitialized;
    _todayTransactions = todayTransactions;
    _monthTransactions = monthTransactions;
    _recurringItems = recurringItems;
    _categoryNames = nextCatNames;
    _savingsGoals = savingsGoals;

    if (inboxSig != _lastFinanceSignature) {
      _lastFinanceSignature = inboxSig;
      _rebuildInbox();
      scheduleMicrotask(_safeNotify);
    }

    if (scheduleSig == _lastScheduleSignature) return;
    _lastScheduleSignature = scheduleSig;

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
    _rebuildInbox();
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

  String _computeScheduleSignature({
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
