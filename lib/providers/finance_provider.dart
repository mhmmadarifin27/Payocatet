import 'package:material_ui/material_ui.dart';

import '../core/utils/formatters.dart';
import '../core/utils/recurring_date_helper.dart';
import '../models/category_model.dart';
import '../models/recurring_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../models/user_profile.dart';
import '../models/user_settings_model.dart';
import '../repositories/finance_repository.dart';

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
  UserSettingsModel _settings = const UserSettingsModel(monthlyBudget: 0);

  int _cachedExpenseMonth = 0;
  int _cachedIncomeMonth = 0;
  int _cachedTodayExpense = 0;
  List<DailyTransactionGroup>? _cachedGroups;

  String _searchQuery = '';
  String? _selectedCategoryId;
  TransactionType? _selectedTypeFilter;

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
  String? get selectedCategoryId => _selectedCategoryId;
  TransactionType? get selectedTypeFilter => _selectedTypeFilter;

  List<CategoryModel> get allCategories => List.unmodifiable(_categories);
  List<TransactionModel> get monthTransactions =>
      List.unmodifiable(_monthTransactions);
  List<RecurringTransaction> get recurringTransactions =>
      List.unmodifiable(_recurringTransactions);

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
    _categories = categories;
    _categoryMap = {for (final c in categories) c.id: c};
    _cachedGroups = null;
  }

  void _rebuildMonthCache(List<TransactionModel> transactions) {
    _monthTransactions = transactions;
    final todayKey = Formatters.dateOnly(DateTime.now());
    var expense = 0;
    var income = 0;
    var today = 0;
    for (final tx in transactions) {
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
    final q = _searchQuery.trim().toLowerCase();
    return _monthTransactions.where((t) {
      if (_selectedTypeFilter != null && t.type != _selectedTypeFilter) {
        return false;
      }
      if (_selectedCategoryId != null && t.categoryId != _selectedCategoryId) {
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

  // Initialization & Reload
  Future<int> initialize({DateTime? today}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final generatedCount =
          await _repository.processRecurringTransactions(today ?? DateTime.now());
      await _reloadAllData();
      return generatedCount;
    } catch (e) {
      _errorMessage = 'Gagal memuat data keuangan: $e';
      notifyListeners();
      return 0;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<int> refresh({DateTime? today}) async {
    _errorMessage = null;
    try {
      final generatedCount =
          await _repository.processRecurringTransactions(today ?? DateTime.now());
      await _reloadAllData();
      return generatedCount;
    } catch (e) {
      _errorMessage = 'Gagal menyegarkan data: $e';
      notifyListeners();
      return 0;
    }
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
    ]);

    _rebuildCategoriesIndex(results[0] as List<CategoryModel>);
    _rebuildMonthCache(results[1] as List<TransactionModel>);
    _recurringTransactions = results[2] as List<RecurringTransaction>;
    _settings = results[3] as UserSettingsModel;
    _lastSyncedAt = DateTime.now();
    notifyListeners();
  }

  // Month Navigation & Filters
  Future<void> changeMonth(int deltaMonths) async {
    _selectedMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + deltaMonths,
      1,
    );
    _errorMessage = null;
    notifyListeners();

    try {
      final txs = await _repository.fetchTransactionsForMonth(
        _selectedMonth.year,
        _selectedMonth.month,
      );
      _rebuildMonthCache(txs);
      notifyListeners();
    } catch (e) {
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
    _selectedCategoryId = _selectedCategoryId == categoryId ? null : categoryId;
    _cachedGroups = null;
    notifyListeners();
  }

  void setTypeFilter(TransactionType? type) {
    _selectedTypeFilter = _selectedTypeFilter == type ? null : type;
    if (_selectedCategoryId != null && _selectedTypeFilter != null) {
      final cat = categoryById(_selectedCategoryId!);
      if (cat != null && cat.type != _selectedTypeFilter) {
        _selectedCategoryId = null;
      }
    }
    _cachedGroups = null;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedTypeFilter = null;
    _cachedGroups = null;
    notifyListeners();
  }

  // Transactions CRUD
  Future<void> saveTransaction(TransactionModel tx) async {
    await _repository.saveTransaction(tx);
    // Pindah otomatis ke bulan transaksi jika user menginput tanggal di bulan lain
    if (tx.date.year != _selectedMonth.year ||
        tx.date.month != _selectedMonth.month) {
      _selectedMonth = DateTime(tx.date.year, tx.date.month, 1);
    }
    final txs = await _repository.fetchTransactionsForMonth(
      _selectedMonth.year,
      _selectedMonth.month,
    );
    _rebuildMonthCache(txs);
    notifyListeners();
  }

  Future<void> deleteTransaction(String transactionId) async {
    await _repository.deleteTransaction(transactionId);
    final txs = await _repository.fetchTransactionsForMonth(
      _selectedMonth.year,
      _selectedMonth.month,
    );
    _rebuildMonthCache(txs);
    notifyListeners();
  }

  // Categories CRUD
  Future<CategoryModel> saveCategory(CategoryModel category) async {
    final saved = await _repository.saveCategory(category);
    _rebuildCategoriesIndex(await _repository.fetchCategories());
    notifyListeners();
    return saved;
  }

  Future<CategoryDeleteOutcome> deleteOrArchiveCategory(
    String categoryId,
  ) async {
    final outcome = await _repository.deleteOrArchiveCategory(categoryId);
    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = null;
    }
    _rebuildCategoriesIndex(await _repository.fetchCategories());
    notifyListeners();
    return outcome;
  }

  Future<void> restoreCategory(String categoryId) async {
    await _repository.restoreCategory(categoryId);
    _rebuildCategoriesIndex(await _repository.fetchCategories());
    notifyListeners();
  }

  // Recurring CRUD
  Future<int> saveRecurring(
    RecurringTransaction recurring, {
    bool processImmediately = true,
  }) async {
    await _repository.saveRecurringTransaction(recurring);
    var generated = 0;
    if (processImmediately && recurring.isActive) {
      generated = await _repository.processRecurringTransactions(DateTime.now());
    }
    await _reloadAllData();
    return generated;
  }

  Future<void> toggleRecurringActive(
    RecurringTransaction recurring,
    bool isActive,
  ) async {
    await _repository.saveRecurringTransaction(
      recurring.copyWith(isActive: isActive),
    );
    _recurringTransactions = await _repository.fetchRecurringTransactions();
    notifyListeners();
  }

  Future<void> deleteRecurring(String recurringId) async {
    await _repository.deleteRecurringTransaction(recurringId);
    await _reloadAllData();
  }

  Future<int> runRecurringCatchUp({DateTime? today}) async {
    final count =
        await _repository.processRecurringTransactions(today ?? DateTime.now());
    await _reloadAllData();
    return count;
  }

  // Budget & Profile
  Future<void> updateMonthlyBudget(int budget) async {
    _settings = await _repository.updateMonthlyBudget(budget);
    notifyListeners();
  }

  void updateProfile(UserProfile updated) {
    _profile = updated;
    notifyListeners();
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
  }

  void resetSessionData() {
    _rebuildCategoriesIndex(const []);
    _rebuildMonthCache(const []);
    _recurringTransactions = const [];
    _settings = const UserSettingsModel(monthlyBudget: 0);
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedTypeFilter = null;
    _errorMessage = null;
    notifyListeners();
  }
}
