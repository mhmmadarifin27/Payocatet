import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/default_categories.dart';
import '../core/utils/formatters.dart';
import '../core/utils/recurring_date_helper.dart';
import '../models/category_model.dart';
import '../models/recurring_model.dart';
import '../models/savings_entry_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../models/user_profile.dart';
import '../models/user_settings_model.dart';
import '../repositories/finance_repository.dart';

enum ActivityDatePreset {
  selectedMonth,
  thisWeek,
  lastMonth,
  last3Months,
  customRange;

  String get label => switch (this) {
        ActivityDatePreset.selectedMonth => 'Bulan Ini',
        ActivityDatePreset.thisWeek => 'Seminggu ini',
        ActivityDatePreset.lastMonth => '1 bulan lalu',
        ActivityDatePreset.last3Months => '3 bulan lalu',
        ActivityDatePreset.customRange => 'Rentang tanggal',
      };
}

class DailyTransactionGroup {
  const DailyTransactionGroup({
    required this.date,
    required this.items,
    required this.expenseTotal,
    required this.incomeTotal,
  });

  final DateTime date;
  final List<TransactionModel> items;
  final int expenseTotal;
  final int incomeTotal;
}

class CategoryBreakdown {
  const CategoryBreakdown({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
  });

  final CategoryModel category;
  final int amount;
  final double percentage;
  final int transactionCount;
}

class FinanceProvider extends ChangeNotifier {
  FinanceProvider({
    required this._repository,
    DateTime? initialMonth,
  }) : _selectedMonth = DateTime(
          (initialMonth ?? DateTime.now()).year,
          (initialMonth ?? DateTime.now()).month,
          1,
        );

  final FinanceRepository _repository;

  DateTime _selectedMonth;
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _lastSyncedAt;

  List<CategoryModel> _categories = [];
  Map<String, CategoryModel> _categoryMap = const {};
  List<TransactionModel> _monthTransactions = [];
  List<RecurringTransaction> _recurringTransactions = [];
  List<SavingsGoalModel> _savingsGoals = [];
  UserSettingsModel _settings = const UserSettingsModel(monthlyBudget: 0);

  int _cachedExpenseMonth = 0;
  int _cachedIncomeMonth = 0;
  int _cachedTodayExpense = 0;
  List<DailyTransactionGroup>? _cachedGroups;
  final Map<String, List<TransactionModel>> _monthCache = {};
  bool _hasInitialized = false;
  Future<int>? _ongoingInit;
  Future<int>? _ongoingRefresh;
  int _monthRequestSeq = 0;

  String _searchQuery = '';
  Set<String> _selectedCategoryIds = {};
  Set<String> _selectedPaymentMethods = {};
  TransactionType? _selectedTypeFilter;
  ActivityDatePreset _activityDatePreset = ActivityDatePreset.selectedMonth;
  DateTime? _customStartDate;
  DateTime? _customEndDate;
  List<TransactionModel>? _rangeTransactions;
  bool _isLoadingActivityFilter = false;
  int _rangeRequestSeq = 0;

  UserProfile _profile = const UserProfile(
    name: 'Pengguna PayoCatet',
    username: '',
    email: '',
    phone: '',
    bio: '',
    location: '',
    avatarColor: Color(0xFF0F766E),
  );

  // Getters
  DateTime get selectedMonth => _selectedMonth;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  UserProfile get profile => _profile;
  UserSettingsModel get settings => _settings;
  int get monthlyBudget => _settings.monthlyBudget;
  String get searchQuery => _searchQuery;
  String? get selectedCategoryId =>
      _selectedCategoryIds.isEmpty ? null : _selectedCategoryIds.first;
  Set<String> get selectedCategoryIds => Set.unmodifiable(_selectedCategoryIds);
  Set<String> get selectedPaymentMethods =>
      Set.unmodifiable(_selectedPaymentMethods);
  TransactionType? get selectedTypeFilter => _selectedTypeFilter;
  ActivityDatePreset get activityDatePreset => _activityDatePreset;
  DateTime? get customStartDate => _customStartDate;
  DateTime? get customEndDate => _customEndDate;
  bool get isLoadingActivityFilter => _isLoadingActivityFilter;

  int get activeFilterCount {
    var count = 0;
    if (_selectedTypeFilter != null) count++;
    if (_selectedCategoryIds.isNotEmpty) count++;
    if (_selectedPaymentMethods.isNotEmpty) count++;
    if (_activityDatePreset != ActivityDatePreset.selectedMonth) count++;
    return count;
  }

  bool get hasActivityFilters =>
      activeFilterCount > 0 || _searchQuery.trim().isNotEmpty;

  String get activityPeriodLabel {
    final now = DateTime.now();
    return switch (_activityDatePreset) {
      ActivityDatePreset.selectedMonth =>
        (_selectedMonth.year == now.year && _selectedMonth.month == now.month)
            ? 'Bulan Ini'
            : Formatters.monthYearId(_selectedMonth),
      ActivityDatePreset.thisWeek => 'Seminggu Ini',
      ActivityDatePreset.lastMonth => '1 Bulan Terakhir',
      ActivityDatePreset.last3Months => '3 Bulan Terakhir',
      ActivityDatePreset.customRange =>
        (_customStartDate != null && _customEndDate != null)
            ? '${Formatters.shortDateId(_customStartDate!)} - ${Formatters.shortDateId(_customEndDate!)}'
            : 'Rentang Tanggal',
    };
  }

  List<CategoryModel> get allCategories => List.unmodifiable(_categories);
  List<TransactionModel> get monthTransactions =>
      List.unmodifiable(_monthTransactions);

  /// Daftar transaksi nyata hari ini (tetap akurat meski pengguna sedang melihat bulan lain).
  List<TransactionModel> get todayTransactions {
    final now = DateTime.now();
    final todayKey = Formatters.dateOnly(now);
    final currentMonthSource = _monthCache[_monthKey(now.year, now.month)] ??
        (_selectedMonth.year == now.year && _selectedMonth.month == now.month
            ? _monthTransactions
            : const <TransactionModel>[]);
    return currentMonthSource
        .where((t) => Formatters.dateOnly(t.date) == todayKey)
        .toList(growable: false);
  }

  List<RecurringTransaction> get recurringTransactions =>
      List.unmodifiable(_recurringTransactions);
  List<SavingsGoalModel> get savingsGoals => List.unmodifiable(_savingsGoals);
  List<SavingsGoalModel> get activeSavingsGoals =>
      _savingsGoals.where((g) => !g.isCompleted).toList(growable: false);
  List<SavingsGoalModel> get completedSavingsGoals =>
      _savingsGoals.where((g) => g.isCompleted).toList(growable: false);
  int get totalSavingsAmount =>
      _savingsGoals.fold<int>(0, (sum, g) => sum + g.currentAmount);
  int get totalSavingsTarget =>
      _savingsGoals.fold<int>(0, (sum, g) => sum + g.targetAmount);

  List<CategoryModel> activeCategories({TransactionType? type}) {
    return _categories
        .where((c) => !c.isArchived && (type == null || c.type == type))
        .toList(growable: false);
  }

  List<CategoryModel> archivedCategories({TransactionType? type}) {
    return _categories
        .where((c) => c.isArchived && (type == null || c.type == type))
        .toList(growable: false);
  }

  CategoryModel? categoryById(String id) => _categoryMap[id];

  int get totalExpenseMonth => _cachedExpenseMonth;

  int get totalIncomeMonth => _cachedIncomeMonth;

  int get netBalanceMonth => _cachedIncomeMonth - _cachedExpenseMonth;

  int get todayExpense => _cachedTodayExpense;

  void _rebuildCategoriesIndex(List<CategoryModel> categories) {
    _categories = DefaultCategories.sortWithOtherLast(categories);
    _categoryMap = {for (final c in _categories) c.id: c};
    _cachedGroups = null;
  }

  String _monthKey(int year, int month) =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  List<TransactionModel> _sortTransactions(Iterable<TransactionModel> items) {
    final sorted = List<TransactionModel>.from(items)
      ..sort((a, b) {
        final dateCmp = b.date.compareTo(a.date);
        if (dateCmp != 0) return dateCmp;
        final aCreated = a.createdAt ?? a.date;
        final bCreated = b.createdAt ?? b.date;
        return bCreated.compareTo(aCreated);
      });
    return sorted;
  }

  List<SavingsGoalModel> _sortSavingsGoals(Iterable<SavingsGoalModel> items) {
    final sorted = List<SavingsGoalModel>.from(items)
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) {
          return a.isCompleted ? 1 : -1;
        }
        final aCreated = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bCreated = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bCreated.compareTo(aCreated);
      });
    return sorted;
  }

  void _rebuildMonthCache(
    List<TransactionModel> transactions, {
    int? year,
    int? month,
  }) {
    final sorted = _sortTransactions(transactions);
    _monthTransactions = sorted;
    _monthCache[_monthKey(
      year ?? _selectedMonth.year,
      month ?? _selectedMonth.month,
    )] = sorted;
    final todayKey = Formatters.dateOnly(DateTime.now());
    var expense = 0;
    var income = 0;
    var today = 0;
    for (final tx in sorted) {
      if (tx.isExpense) {
        expense += tx.amount;
        if (Formatters.dateOnly(tx.date) == todayKey) {
          today += tx.amount;
        }
      } else {
        income += tx.amount;
      }
    }
    _cachedExpenseMonth = expense;
    _cachedIncomeMonth = income;
    _cachedTodayExpense = today;
    _cachedGroups = null;
  }

  void _upsertTransactionInLocalCache(TransactionModel tx) {
    final key = _monthKey(tx.date.year, tx.date.month);
    final isSelectedMonth =
        tx.date.year == _selectedMonth.year &&
        tx.date.month == _selectedMonth.month;

    if (isSelectedMonth) {
      final list = List<TransactionModel>.from(_monthTransactions);
      final idx = list.indexWhere((t) => t.id == tx.id);
      if (idx >= 0) {
        list[idx] = tx;
      } else {
        list.add(tx);
      }
      _rebuildMonthCache(list);
      return;
    }

    // Hapus versi lama jika tanggal transaksi pindah dari bulan yang sedang dibuka
    if (_monthTransactions.any((t) => t.id == tx.id)) {
      _rebuildMonthCache(
        _monthTransactions.where((t) => t.id != tx.id).toList(),
      );
    }

    final cachedTarget = _monthCache[key];
    if (cachedTarget != null) {
      final list = List<TransactionModel>.from(cachedTarget);
      final idx = list.indexWhere((t) => t.id == tx.id);
      if (idx >= 0) {
        list[idx] = tx;
      } else {
        list.add(tx);
      }
      _monthCache[key] = _sortTransactions(list);
    }
  }

  double get budgetUsageRatio {
    if (monthlyBudget <= 0) return 0;
    return totalExpenseMonth / monthlyBudget;
  }

  int get budgetRemaining => monthlyBudget - totalExpenseMonth;

  double averageDailyAmount(TransactionType type, {DateTime? referenceNow}) {
    final total =
        type == TransactionType.expense ? totalExpenseMonth : totalIncomeMonth;
    if (total == 0) return 0;

    final now = referenceNow ?? DateTime.now();
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;
    final days = isCurrentMonth
        ? now.day
        : RecurringDateHelper.daysInMonth(
            _selectedMonth.year,
            _selectedMonth.month,
          );
    return total / (days <= 0 ? 1 : days);
  }

  List<TransactionModel> get filteredTransactions {
    final source = _activityDatePreset == ActivityDatePreset.selectedMonth
        ? _monthTransactions
        : (_rangeTransactions ?? const <TransactionModel>[]);
    final q = _searchQuery.trim().toLowerCase();
    return source.where((t) {
      if (_selectedTypeFilter != null && t.type != _selectedTypeFilter) {
        return false;
      }
      if (_selectedCategoryIds.isNotEmpty &&
          !_selectedCategoryIds.contains(t.categoryId)) {
        return false;
      }
      if (_selectedPaymentMethods.isNotEmpty &&
          !_selectedPaymentMethods.contains(t.paymentMethod)) {
        return false;
      }
      if (q.isNotEmpty) {
        final catName = categoryById(t.categoryId)?.name.toLowerCase() ?? '';
        final noteMatch = t.note.toLowerCase().contains(q);
        final catMatch = catName.contains(q);
        final payMatch = t.paymentMethod.toLowerCase().contains(q);
        if (!noteMatch && !catMatch && !payMatch) return false;
      }
      return true;
    }).toList(growable: false);
  }

  int get filteredNetAmount {
    var net = 0;
    for (final tx in filteredTransactions) {
      net += tx.isIncome ? tx.amount : -tx.amount;
    }
    return net;
  }

  List<DailyTransactionGroup> get groupedTransactions {
    if (_cachedGroups != null) return _cachedGroups!;
    final map = <String, List<TransactionModel>>{};
    for (final tx in filteredTransactions) {
      final key = Formatters.dateOnly(tx.date);
      map.putIfAbsent(key, () => []).add(tx);
    }

    final sortedKeys = map.keys.toList()..sort((a, b) => b.compareTo(a));
    _cachedGroups = sortedKeys.map((key) {
      final items = map[key]!;
      var expense = 0;
      var income = 0;
      for (final item in items) {
        if (item.isExpense) {
          expense += item.amount;
        } else {
          income += item.amount;
        }
      }
      return DailyTransactionGroup(
        date: Formatters.parseDateOnly(key),
        items: items,
        expenseTotal: expense,
        incomeTotal: income,
      );
    }).toList(growable: false);
    return _cachedGroups!;
  }

  List<CategoryBreakdown> categoryBreakdown(TransactionType type) {
    final filtered = _monthTransactions.where((t) => t.type == type).toList();
    final grandTotal = filtered.fold<int>(0, (sum, t) => sum + t.amount);
    if (grandTotal <= 0) return const [];

    final sums = <String, int>{};
    final counts = <String, int>{};
    for (final tx in filtered) {
      sums[tx.categoryId] = (sums[tx.categoryId] ?? 0) + tx.amount;
      counts[tx.categoryId] = (counts[tx.categoryId] ?? 0) + 1;
    }

    final entries = sums.entries.map((entry) {
      final category = categoryById(entry.key) ??
          CategoryModel(
            id: entry.key,
            name: 'Kategori Dihapus',
            type: type,
            iconKey: 'more_horiz',
            colorHex: '#64748B',
            isArchived: true,
          );
      return CategoryBreakdown(
        category: category,
        amount: entry.value,
        percentage: (entry.value / grandTotal) * 100,
        transactionCount: counts[entry.key] ?? 0,
      );
    }).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    return entries;
  }

  bool _hasDueRecurring(DateTime today) {
    final normalizedToday = Formatters.stripTime(today);
    return _recurringTransactions.any(
      (r) => r.isActive && !r.nextRunDate.isAfter(normalizedToday),
    );
  }

  /// Memastikan inisialisasi hanya berjalan sekali meski dipicu preload saat splash
  /// lalu dilanjutkan oleh [MainNavigation].
  Future<int> ensureInitialized({DateTime? today}) {
    if (_hasInitialized) return Future<int>.value(0);
    final ongoing = _ongoingInit;
    if (ongoing != null) return ongoing;
    final future = initialize(today: today);
    _ongoingInit = future;
    future.whenComplete(() {
      if (identical(_ongoingInit, future)) {
        _ongoingInit = null;
      }
    });
    return future;
  }

  // Initialization & Reload
  Future<int> initialize({DateTime? today}) async {
    _isLoading = !_hasInitialized;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = today ?? DateTime.now();
      // 1 batch paralel langsung memuat semua data agar UI muncul secepat mungkin
      await _reloadAllData();
      _hasInitialized = true;

      // Hanya panggil RPC recurring jika memang ada jadwal aktif yang jatuh tempo hari ini
      if (_hasDueRecurring(now)) {
        final generatedCount =
            await _repository.processRecurringTransactions(now);
        if (generatedCount > 0) {
          await _reloadTransactionsAndRecurring();
        }
        return generatedCount;
      }
      return 0;
    } catch (e) {
      _errorMessage = 'Gagal memuat data keuangan: $e';
      notifyListeners();
      return 0;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<int> refresh({DateTime? today}) {
    final ongoing = _ongoingRefresh;
    if (ongoing != null) return ongoing;

    final future = _runRefresh(today: today);
    _ongoingRefresh = future;
    future.whenComplete(() {
      if (identical(_ongoingRefresh, future)) {
        _ongoingRefresh = null;
      }
    });
    return future;
  }

  Future<int> _runRefresh({DateTime? today}) async {
    _errorMessage = null;
    try {
      final now = today ?? DateTime.now();
      _monthCache.clear();
      // Langsung 1 round-trip paralel tanpa diblokir RPC recurring
      await _reloadAllData();
      _hasInitialized = true;

      if (_hasDueRecurring(now)) {
        final generatedCount =
            await _repository.processRecurringTransactions(now);
        if (generatedCount > 0) {
          await _reloadTransactionsAndRecurring();
        }
        return generatedCount;
      }
      return 0;
    } catch (e) {
      _errorMessage = 'Gagal menyegarkan data: $e';
      notifyListeners();
      return 0;
    }
  }

  Future<void> _reloadTransactionsAndRecurring() async {
    final results = await Future.wait([
      _repository.fetchTransactionsForMonth(
        _selectedMonth.year,
        _selectedMonth.month,
      ),
      _repository.fetchRecurringTransactions(),
    ]);
    _rebuildMonthCache(results[0] as List<TransactionModel>);
    _recurringTransactions = results[1] as List<RecurringTransaction>;
    _lastSyncedAt = DateTime.now();
    notifyListeners();
  }

  Future<void> _reloadAllData() async {
    final results = await Future.wait([
      _repository.fetchCategories(),
      _repository.fetchTransactionsForMonth(
        _selectedMonth.year,
        _selectedMonth.month,
      ),
      _repository.fetchRecurringTransactions(),
      _repository.fetchUserSettings(),
      _repository.fetchSavingsGoals(),
    ]);

    _rebuildCategoriesIndex(results[0] as List<CategoryModel>);
    _rebuildMonthCache(results[1] as List<TransactionModel>);
    _recurringTransactions = results[2] as List<RecurringTransaction>;
    _settings = results[3] as UserSettingsModel;
    _savingsGoals = _sortSavingsGoals(results[4] as List<SavingsGoalModel>);
    if (_activityDatePreset != ActivityDatePreset.selectedMonth) {
      final range = _resolveDateRange(
        _activityDatePreset,
        customStart: _customStartDate,
        customEnd: _customEndDate,
      );
      if (range != null) {
        _rangeTransactions = await _repository.fetchTransactionsByDateRange(
          range.$1,
          range.$2,
        );
        _cachedGroups = null;
      }
    }
    _lastSyncedAt = DateTime.now();
    notifyListeners();
  }

  (DateTime, DateTime)? _resolveDateRange(
    ActivityDatePreset preset, {
    DateTime? customStart,
    DateTime? customEnd,
    DateTime? referenceNow,
  }) {
    final today = Formatters.stripTime(referenceNow ?? DateTime.now());
    return switch (preset) {
      ActivityDatePreset.selectedMonth => null,
      ActivityDatePreset.thisWeek => (
          today.subtract(const Duration(days: 6)),
          today,
        ),
      ActivityDatePreset.lastMonth => (
          today.subtract(const Duration(days: 29)),
          today,
        ),
      ActivityDatePreset.last3Months => (
          today.subtract(const Duration(days: 89)),
          today,
        ),
      ActivityDatePreset.customRange =>
        (customStart != null && customEnd != null)
            ? (
                Formatters.stripTime(customStart),
                Formatters.stripTime(customEnd),
              )
            : null,
    };
  }

  // Month Navigation & Filters
  Future<void> changeMonth(int deltaMonths) async {
    _selectedMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + deltaMonths,
      1,
    );
    _activityDatePreset = ActivityDatePreset.selectedMonth;
    _customStartDate = null;
    _customEndDate = null;
    _rangeTransactions = null;
    _cachedGroups = null;
    _errorMessage = null;

    final targetYear = _selectedMonth.year;
    final targetMonth = _selectedMonth.month;
    final key = _monthKey(targetYear, targetMonth);
    final reqSeq = ++_monthRequestSeq;

    // Tampilkan data dari cache bulan seketika bila sudah pernah dibuka
    final cached = _monthCache[key];
    if (cached != null) {
      _rebuildMonthCache(cached, year: targetYear, month: targetMonth);
    }
    notifyListeners();

    try {
      final txs = await _repository.fetchTransactionsForMonth(
        targetYear,
        targetMonth,
      );
      if (reqSeq != _monthRequestSeq) return;
      _rebuildMonthCache(txs, year: targetYear, month: targetMonth);
      notifyListeners();
    } catch (e) {
      if (reqSeq != _monthRequestSeq) return;
      _errorMessage = 'Gagal memuat bulan yang dipilih: $e';
      notifyListeners();
    }
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;
    _searchQuery = value;
    _cachedGroups = null;
    notifyListeners();
  }

  void setCategoryFilter(String? categoryId) {
    if (categoryId == null) {
      _selectedCategoryIds = {};
    } else if (_selectedCategoryIds.contains(categoryId)) {
      _selectedCategoryIds = {..._selectedCategoryIds}..remove(categoryId);
    } else {
      _selectedCategoryIds = {..._selectedCategoryIds, categoryId};
    }
    _cachedGroups = null;
    notifyListeners();
  }

  void setTypeFilter(TransactionType? type) {
    _selectedTypeFilter = _selectedTypeFilter == type ? null : type;
    if (_selectedTypeFilter != null && _selectedCategoryIds.isNotEmpty) {
      _selectedCategoryIds = _selectedCategoryIds.where((id) {
        final cat = categoryById(id);
        return cat == null || cat.type == _selectedTypeFilter;
      }).toSet();
    }
    _cachedGroups = null;
    notifyListeners();
  }

  void togglePaymentMethodFilter(String method) {
    if (_selectedPaymentMethods.contains(method)) {
      _selectedPaymentMethods = {..._selectedPaymentMethods}..remove(method);
    } else {
      _selectedPaymentMethods = {..._selectedPaymentMethods, method};
    }
    _cachedGroups = null;
    notifyListeners();
  }

  Future<void> applyActivityFilters({
    TransactionType? typeFilter,
    Set<String> categoryIds = const {},
    Set<String> paymentMethods = const {},
    ActivityDatePreset datePreset = ActivityDatePreset.selectedMonth,
    DateTime? customStartDate,
    DateTime? customEndDate,
  }) async {
    _selectedTypeFilter = typeFilter;
    _selectedCategoryIds = Set<String>.from(categoryIds);
    _selectedPaymentMethods = Set<String>.from(paymentMethods);
    _activityDatePreset = datePreset;
    _customStartDate =
        datePreset == ActivityDatePreset.customRange ? customStartDate : null;
    _customEndDate =
        datePreset == ActivityDatePreset.customRange ? customEndDate : null;
    _cachedGroups = null;

    final range = _resolveDateRange(
      datePreset,
      customStart: _customStartDate,
      customEnd: _customEndDate,
    );

    if (range == null) {
      _rangeTransactions = null;
      _isLoadingActivityFilter = false;
      notifyListeners();
      return;
    }

    final reqSeq = ++_rangeRequestSeq;
    _isLoadingActivityFilter = true;
    notifyListeners();

    try {
      final fetched = await _repository.fetchTransactionsByDateRange(
        range.$1,
        range.$2,
      );
      if (reqSeq != _rangeRequestSeq) return;
      _rangeTransactions = _sortTransactions(fetched);
      _cachedGroups = null;
    } catch (e) {
      if (reqSeq != _rangeRequestSeq) return;
      _errorMessage = 'Gagal menerapkan filter tanggal: $e';
    } finally {
      if (reqSeq == _rangeRequestSeq) {
        _isLoadingActivityFilter = false;
        notifyListeners();
      }
    }
  }

  void clearFilters({bool clearSearch = true}) {
    if (clearSearch) {
      _searchQuery = '';
    }
    _selectedCategoryIds = {};
    _selectedPaymentMethods = {};
    _selectedTypeFilter = null;
    _activityDatePreset = ActivityDatePreset.selectedMonth;
    _customStartDate = null;
    _customEndDate = null;
    _rangeTransactions = null;
    _isLoadingActivityFilter = false;
    _cachedGroups = null;
    notifyListeners();
  }

  void _syncRangeTransactionOnUpsert(TransactionModel saved) {
    if (_activityDatePreset == ActivityDatePreset.selectedMonth ||
        _rangeTransactions == null) {
      return;
    }
    final range = _resolveDateRange(
      _activityDatePreset,
      customStart: _customStartDate,
      customEnd: _customEndDate,
    );
    if (range == null) return;
    final d = Formatters.stripTime(saved.date);
    final inRange = !d.isBefore(range.$1) && !d.isAfter(range.$2);
    final list = List<TransactionModel>.from(_rangeTransactions!);
    final idx = list.indexWhere((t) => t.id == saved.id);
    if (inRange) {
      if (idx >= 0) {
        list[idx] = saved;
      } else {
        list.add(saved);
      }
      _rangeTransactions = _sortTransactions(list);
    } else if (idx >= 0) {
      list.removeAt(idx);
      _rangeTransactions = list;
    }
    _cachedGroups = null;
  }

  // Transactions CRUD
  Future<void> saveTransaction(TransactionModel tx) async {
    final saved = await _repository.saveTransaction(tx);
    final movedMonth = saved.date.year != _selectedMonth.year ||
        saved.date.month != _selectedMonth.month;

    if (movedMonth) {
      _selectedMonth = DateTime(saved.date.year, saved.date.month, 1);
      final txs = await _repository.fetchTransactionsForMonth(
        _selectedMonth.year,
        _selectedMonth.month,
      );
      _rebuildMonthCache(txs);
    } else {
      // Langsung perbarui cache lokal dari respons server (hemat 1 round-trip)
      _upsertTransactionInLocalCache(saved);
    }
    _syncRangeTransactionOnUpsert(saved);
    notifyListeners();
  }

  Future<void> deleteTransaction(String transactionId) async {
    final previous = List<TransactionModel>.from(_monthTransactions);
    final previousRange = _rangeTransactions != null
        ? List<TransactionModel>.from(_rangeTransactions!)
        : null;
    _rebuildMonthCache(
      _monthTransactions.where((t) => t.id != transactionId).toList(),
    );
    if (_rangeTransactions != null) {
      _rangeTransactions =
          _rangeTransactions!.where((t) => t.id != transactionId).toList();
      _cachedGroups = null;
    }
    notifyListeners();

    try {
      await _repository.deleteTransaction(transactionId);
    } catch (_) {
      _rebuildMonthCache(previous);
      _rangeTransactions = previousRange;
      _cachedGroups = null;
      notifyListeners();
      rethrow;
    }
  }

  // Categories CRUD
  Future<CategoryModel> saveCategory(CategoryModel category) async {
    final saved = await _repository.saveCategory(category);
    final updated = List<CategoryModel>.from(_categories);
    final idx = updated.indexWhere((c) => c.id == saved.id);
    if (idx >= 0) {
      updated[idx] = saved;
    } else {
      updated.add(saved);
    }
    _rebuildCategoriesIndex(updated);
    notifyListeners();
    return saved;
  }

  Future<CategoryDeleteOutcome> deleteOrArchiveCategory(
    String categoryId,
  ) async {
    final outcome = await _repository.deleteOrArchiveCategory(categoryId);
    if (_selectedCategoryIds.contains(categoryId)) {
      _selectedCategoryIds = {..._selectedCategoryIds}..remove(categoryId);
    }
    final updated = List<CategoryModel>.from(_categories);
    if (outcome == CategoryDeleteOutcome.archived) {
      final idx = updated.indexWhere((c) => c.id == categoryId);
      if (idx >= 0) {
        updated[idx] = updated[idx].copyWith(isArchived: true);
      }
    } else {
      updated.removeWhere((c) => c.id == categoryId);
    }
    _rebuildCategoriesIndex(updated);
    notifyListeners();
    return outcome;
  }

  Future<void> restoreCategory(String categoryId) async {
    final restored = await _repository.restoreCategory(categoryId);
    final updated = List<CategoryModel>.from(_categories);
    final idx = updated.indexWhere((c) => c.id == restored.id);
    if (idx >= 0) {
      updated[idx] = restored;
    }
    _rebuildCategoriesIndex(updated);
    notifyListeners();
  }

  // Recurring CRUD
  Future<int> saveRecurring(
    RecurringTransaction recurring, {
    bool processImmediately = true,
  }) async {
    final saved = await _repository.saveRecurringTransaction(recurring);
    var generated = 0;
    if (processImmediately &&
        saved.isActive &&
        !saved.nextRunDate.isAfter(Formatters.stripTime(DateTime.now()))) {
      generated = await _repository.processRecurringTransactions(DateTime.now());
      await _reloadTransactionsAndRecurring();
    } else {
      final updated = List<RecurringTransaction>.from(_recurringTransactions);
      final idx = updated.indexWhere((r) => r.id == saved.id);
      if (idx >= 0) {
        updated[idx] = saved;
      } else {
        updated.add(saved);
      }
      updated.sort((a, b) => a.nextRunDate.compareTo(b.nextRunDate));
      _recurringTransactions = updated;
      notifyListeners();
    }
    return generated;
  }

  Future<void> toggleRecurringActive(
    RecurringTransaction recurring,
    bool isActive,
  ) async {
    final previous = List<RecurringTransaction>.from(_recurringTransactions);
    final optimistic = List<RecurringTransaction>.from(_recurringTransactions);
    final idx = optimistic.indexWhere((r) => r.id == recurring.id);
    if (idx >= 0) {
      optimistic[idx] = recurring.copyWith(isActive: isActive);
      _recurringTransactions = optimistic;
      notifyListeners();
    }

    try {
      final saved = await _repository.saveRecurringTransaction(
        recurring.copyWith(isActive: isActive),
      );
      final synced = List<RecurringTransaction>.from(_recurringTransactions);
      final syncedIdx = synced.indexWhere((r) => r.id == saved.id);
      if (syncedIdx >= 0) {
        synced[syncedIdx] = saved;
        _recurringTransactions = synced;
        notifyListeners();
      }
    } catch (_) {
      _recurringTransactions = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteRecurring(String recurringId) async {
    final previous = List<RecurringTransaction>.from(_recurringTransactions);
    _recurringTransactions =
        _recurringTransactions.where((r) => r.id != recurringId).toList();
    notifyListeners();

    try {
      await _repository.deleteRecurringTransaction(recurringId);
    } catch (_) {
      _recurringTransactions = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<int> runRecurringCatchUp({DateTime? today}) async {
    final count =
        await _repository.processRecurringTransactions(today ?? DateTime.now());
    if (count > 0) {
      await _reloadTransactionsAndRecurring();
    }
    return count;
  }

  // Tabungan (Celengan Target) CRUD & Mutasi
  Future<SavingsGoalModel> saveSavingsGoal(SavingsGoalModel goal) async {
    final saved = await _repository.saveSavingsGoal(goal);
    final updated = List<SavingsGoalModel>.from(_savingsGoals);
    final idx = updated.indexWhere((g) => g.id == saved.id);
    if (idx >= 0) {
      updated[idx] = saved;
    } else {
      updated.add(saved);
    }
    _savingsGoals = _sortSavingsGoals(updated);
    notifyListeners();
    return saved;
  }

  Future<void> deleteSavingsGoal(String goalId) async {
    final previous = List<SavingsGoalModel>.from(_savingsGoals);
    _savingsGoals = _savingsGoals.where((g) => g.id != goalId).toList();
    notifyListeners();

    try {
      await _repository.deleteSavingsGoal(goalId);
    } catch (_) {
      _savingsGoals = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<List<SavingsEntryModel>> fetchSavingsEntries(String goalId) {
    return _repository.fetchSavingsEntries(goalId);
  }

  String? _resolveSavingsCashflowCategoryId(SavingsEntryType type) {
    if (type == SavingsEntryType.deposit) {
      final expenses = activeCategories(type: TransactionType.expense);
      if (expenses.isEmpty) return null;
      for (final c in expenses) {
        if (c.iconKey == 'savings' ||
            c.name.toLowerCase().contains('tabung')) {
          return c.id;
        }
      }
      for (final c in expenses) {
        if (c.iconKey == 'more_horiz' ||
            c.name.toLowerCase().contains('lainnya')) {
          return c.id;
        }
      }
      return expenses.first.id;
    }

    final incomes = activeCategories(type: TransactionType.income);
    if (incomes.isEmpty) return null;
    for (final c in incomes) {
      if (c.iconKey == 'savings' || c.name.toLowerCase().contains('tabung')) {
        return c.id;
      }
    }
    return incomes.first.id;
  }

  String _buildLinkedSavingsNote({
    required SavingsGoalModel goal,
    required SavingsEntryType type,
    required String note,
  }) {
    final trimmed = note.trim();
    final raw = trimmed.isNotEmpty
        ? '${type.label} ${goal.name}: $trimmed'
        : '${type.label} Tabungan: ${goal.name}';
    return raw.length > 60 ? raw.substring(0, 60) : raw;
  }

  Future<SavingsGoalModel> recordSavingsEntry({
    required SavingsGoalModel goal,
    required SavingsEntryType type,
    required int amount,
    String note = '',
    DateTime? date,
    bool syncWithCashflow = true,
    String paymentMethod = 'Tunai',
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Nominal harus lebih dari Rp 0');
    }
    if (type == SavingsEntryType.withdraw && amount > goal.currentAmount) {
      throw StateError('Saldo tabungan tidak mencukupi untuk penarikan ini');
    }

    final entryDate = Formatters.stripTime(date ?? DateTime.now());
    TransactionModel? linkedTx;

    if (syncWithCashflow) {
      final categoryId = _resolveSavingsCashflowCategoryId(type);
      if (categoryId != null) {
        linkedTx = await _repository.saveTransaction(
          TransactionModel(
            id: '',
            categoryId: categoryId,
            type: type == SavingsEntryType.deposit
                ? TransactionType.expense
                : TransactionType.income,
            amount: amount,
            note: _buildLinkedSavingsNote(goal: goal, type: type, note: note),
            paymentMethod: paymentMethod,
            date: entryDate,
          ),
        );
      }
    }

    try {
      final updatedGoal = await _repository.recordSavingsEntry(
        goalId: goal.id,
        type: type,
        amount: amount,
        note: note,
        date: entryDate,
        linkedTransactionId: linkedTx?.id,
      );

      final nextGoals = List<SavingsGoalModel>.from(_savingsGoals);
      final goalIdx = nextGoals.indexWhere((g) => g.id == updatedGoal.id);
      if (goalIdx >= 0) {
        nextGoals[goalIdx] = updatedGoal;
      } else {
        nextGoals.add(updatedGoal);
      }
      _savingsGoals = _sortSavingsGoals(nextGoals);

      if (linkedTx != null) {
        _upsertTransactionInLocalCache(linkedTx);
      }
      notifyListeners();
      return updatedGoal;
    } catch (_) {
      // Rollback transaksi tertaut bila pencatatan mutasi celengan gagal
      if (linkedTx != null) {
        try {
          await _repository.deleteTransaction(linkedTx.id);
        } catch (_) {}
      }
      rethrow;
    }
  }

  // Budget & Profile
  Future<void> updateMonthlyBudget(int budget) async {
    _settings = await _repository.updateMonthlyBudget(budget);
    notifyListeners();
  }

  String _profileStorageKey(String email) {
    final normalized = email.trim().toLowerCase();
    return 'payocatet_profile_${normalized.isEmpty ? 'local' : normalized}';
  }

  Future<void> _persistProfileLocal(UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _profileStorageKey(profile.email),
        jsonEncode(profile.toStorageJson()),
      );
    } catch (_) {
      // Abaikan jika plugin SharedPreferences tidak aktif (mis. lingkungan test)
    }
  }

  Future<void> _restoreProfileLocal(String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_profileStorageKey(email));
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        _profile = _profile.mergeFromStorageJson(map);
        notifyListeners();
      }
    } catch (_) {
      // Abaikan bila data lokal rusak atau tidak tersedia
    }
  }

  void updateProfile(UserProfile updated) {
    _profile = updated;
    notifyListeners();
    _persistProfileLocal(updated);
  }

  void syncProfileFromAuth({
    required String name,
    required String email,
  }) {
    final username =
        email.contains('@') ? email.split('@').first : _profile.username;
    _profile = _profile.copyWith(
      name: name.isNotEmpty ? name : _profile.name,
      email: email.isNotEmpty ? email : _profile.email,
      username: username,
    );
    notifyListeners();
    _restoreProfileLocal(email);
  }

  void resetSessionData() {
    _hasInitialized = false;
    _ongoingInit = null;
    _ongoingRefresh = null;
    _monthCache.clear();
    _rebuildCategoriesIndex(const []);
    _rebuildMonthCache(const []);
    _recurringTransactions = const [];
    _savingsGoals = const [];
    _settings = const UserSettingsModel(monthlyBudget: 0);
    _profile = const UserProfile(
      name: 'Pengguna PayoCatet',
      username: '',
      email: '',
      phone: '',
      bio: '',
      location: '',
      avatarColor: Color(0xFF0F766E),
    );
    _searchQuery = '';
    _selectedCategoryIds = {};
    _selectedPaymentMethods = {};
    _selectedTypeFilter = null;
    _activityDatePreset = ActivityDatePreset.selectedMonth;
    _customStartDate = null;
    _customEndDate = null;
    _rangeTransactions = null;
    _isLoadingActivityFilter = false;
    _errorMessage = null;
    notifyListeners();
  }
}
