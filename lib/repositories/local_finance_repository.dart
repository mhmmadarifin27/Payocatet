import 'package:uuid/uuid.dart';

import '../core/constants/default_categories.dart';
import '../core/utils/formatters.dart';
import '../core/utils/recurring_date_helper.dart';
import '../models/category_model.dart';
import '../models/recurring_model.dart';
import '../models/transaction_model.dart';
import '../models/user_settings_model.dart';
import 'finance_repository.dart';

/// Implementasi repository in-memory tanpa data dummy transaksi
/// (dipakai untuk unit/widget testing atau mode offline bersih).
class LocalFinanceRepository implements FinanceRepository {
  LocalFinanceRepository() : _uuid = const Uuid() {
    _categories.addAll(DefaultCategories.createDefaults());
  }

  final Uuid _uuid;
  final List<CategoryModel> _categories = [];
  final List<TransactionModel> _transactions = [];
  final List<RecurringTransaction> _recurring = [];
  UserSettingsModel _settings = const UserSettingsModel(monthlyBudget: 0);

  @override
  Future<List<CategoryModel>> fetchCategories() async {
    return List.unmodifiable(_categories);
  }

  @override
  Future<CategoryModel> saveCategory(CategoryModel category) async {
    final normalized = category.id.isEmpty
        ? category.copyWith(id: _uuid.v4(), createdAt: DateTime.now())
        : category;

    final idx = _categories.indexWhere((c) => c.id == normalized.id);
    if (idx >= 0) {
      _categories[idx] = normalized;
    } else {
      _categories.add(normalized);
    }
    return normalized;
  }

  @override
  Future<CategoryDeleteOutcome> deleteOrArchiveCategory(
    String categoryId,
  ) async {
    final isUsedInTx = _transactions.any((t) => t.categoryId == categoryId);
    final isUsedInRecurring = _recurring.any((r) => r.categoryId == categoryId);

    if (isUsedInTx || isUsedInRecurring) {
      final idx = _categories.indexWhere((c) => c.id == categoryId);
      if (idx >= 0) {
        _categories[idx] = _categories[idx].copyWith(isArchived: true);
      }
      return CategoryDeleteOutcome.archived;
    }

    _categories.removeWhere((c) => c.id == categoryId);
    return CategoryDeleteOutcome.deleted;
  }

  @override
  Future<CategoryModel> restoreCategory(String categoryId) async {
    final idx = _categories.indexWhere((c) => c.id == categoryId);
    if (idx < 0) {
      throw StateError('Kategori tidak ditemukan');
    }
    final restored = _categories[idx].copyWith(isArchived: false);
    _categories[idx] = restored;
    return restored;
  }

  @override
  Future<List<TransactionModel>> fetchTransactionsForMonth(
    int year,
    int month,
  ) async {
    final items = _transactions
        .where((t) => t.date.year == year && t.date.month == month)
        .toList()
      ..sort((a, b) {
        final dateCmp = b.date.compareTo(a.date);
        if (dateCmp != 0) return dateCmp;
        final aCreated = a.createdAt ?? a.date;
        final bCreated = b.createdAt ?? b.date;
        return bCreated.compareTo(aCreated);
      });
    return items;
  }

  @override
  Future<TransactionModel> saveTransaction(TransactionModel transaction) async {
    final normalized = transaction.id.isEmpty
        ? transaction.copyWith(
            id: _uuid.v4(),
            date: Formatters.stripTime(transaction.date),
            createdAt: DateTime.now(),
          )
        : transaction.copyWith(
            date: Formatters.stripTime(transaction.date),
            createdAt: transaction.createdAt ?? DateTime.now(),
          );

    final idx = _transactions.indexWhere((t) => t.id == normalized.id);
    if (idx >= 0) {
      _transactions[idx] = normalized;
    } else {
      _transactions.add(normalized);
    }
    return normalized;
  }

  @override
  Future<void> deleteTransaction(String transactionId) async {
    _transactions.removeWhere((t) => t.id == transactionId);
  }

  @override
  Future<List<RecurringTransaction>> fetchRecurringTransactions() async {
    final list = List<RecurringTransaction>.from(_recurring)
      ..sort((a, b) => a.nextRunDate.compareTo(b.nextRunDate));
    return list;
  }

  @override
  Future<RecurringTransaction> saveRecurringTransaction(
    RecurringTransaction recurring,
  ) async {
    final normalized = recurring.id.isEmpty
        ? recurring.copyWith(
            id: _uuid.v4(),
            startDate: Formatters.stripTime(recurring.startDate),
            nextRunDate: Formatters.stripTime(recurring.nextRunDate),
            createdAt: DateTime.now(),
          )
        : recurring.copyWith(
            startDate: Formatters.stripTime(recurring.startDate),
            nextRunDate: Formatters.stripTime(recurring.nextRunDate),
          );

    final idx = _recurring.indexWhere((r) => r.id == normalized.id);
    if (idx >= 0) {
      _recurring[idx] = normalized;
    } else {
      _recurring.add(normalized);
    }
    return normalized;
  }

  @override
  Future<void> deleteRecurringTransaction(String recurringId) async {
    for (var i = 0; i < _transactions.length; i++) {
      if (_transactions[i].recurringId == recurringId) {
        final t = _transactions[i];
        _transactions[i] = TransactionModel(
          id: t.id,
          categoryId: t.categoryId,
          recurringId: null,
          type: t.type,
          amount: t.amount,
          note: t.note,
          paymentMethod: t.paymentMethod,
          date: t.date,
          createdAt: t.createdAt,
        );
      }
    }
    _recurring.removeWhere((r) => r.id == recurringId);
  }

  @override
  Future<int> processRecurringTransactions(DateTime today) async {
    final normalizedToday = Formatters.stripTime(today);
    var insertedCount = 0;

    for (var i = 0; i < _recurring.length; i++) {
      final rec = _recurring[i];
      if (!rec.isActive || rec.nextRunDate.isAfter(normalizedToday)) {
        continue;
      }

      final result = RecurringDateHelper.computeCatchUp(
        startDate: rec.startDate,
        nextRunDate: rec.nextRunDate,
        frequency: rec.frequency,
        today: normalizedToday,
      );

      for (final runDate in result.dueDates) {
        final exists = _transactions.any(
          (t) =>
              t.recurringId == rec.id &&
              Formatters.dateOnly(t.date) == Formatters.dateOnly(runDate),
        );
        if (!exists) {
          _transactions.add(
            TransactionModel(
              id: _uuid.v4(),
              categoryId: rec.categoryId,
              recurringId: rec.id,
              type: rec.type,
              amount: rec.amount,
              note: rec.note,
              paymentMethod: rec.paymentMethod,
              date: runDate,
              createdAt: DateTime.now(),
            ),
          );
          insertedCount++;
        }
      }

      _recurring[i] = rec.copyWith(nextRunDate: result.newNextRunDate);
    }

    return insertedCount;
  }

  @override
  Future<UserSettingsModel> fetchUserSettings() async => _settings;

  @override
  Future<UserSettingsModel> updateMonthlyBudget(int monthlyBudget) async {
    _settings = _settings.copyWith(
      monthlyBudget: monthlyBudget < 0 ? 0 : monthlyBudget,
      updatedAt: DateTime.now(),
    );
    return _settings;
  }
}
