import '../models/category_model.dart';
import '../models/recurring_model.dart';
import '../models/savings_entry_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../models/user_settings_model.dart';

enum CategoryDeleteOutcome { deleted, archived }

/// Kontrak penyimpanan data PayoCatet.
/// Implementasi lokal ([LocalFinanceRepository]) dipakai di Tahap A,
/// dan nanti dapat ditukar langsung ke SupabaseFinanceRepository tanpa mengubah UI.
abstract class FinanceRepository {
  Future<List<CategoryModel>> fetchCategories();
  Future<CategoryModel> saveCategory(CategoryModel category);
  Future<CategoryDeleteOutcome> deleteOrArchiveCategory(String categoryId);
  Future<CategoryModel> restoreCategory(String categoryId);

  Future<List<TransactionModel>> fetchTransactionsForMonth(int year, int month);
  Future<List<TransactionModel>> fetchTransactionsByDateRange(
    DateTime startDate,
    DateTime endDate,
  );
  Future<TransactionModel> saveTransaction(TransactionModel transaction);
  Future<void> deleteTransaction(String transactionId);

  Future<List<RecurringTransaction>> fetchRecurringTransactions();
  Future<RecurringTransaction> saveRecurringTransaction(
    RecurringTransaction recurring,
  );
  Future<void> deleteRecurringTransaction(String recurringId);

  /// Memproses seluruh jadwal aktif yang sudah jatuh tempo (`next_run_date <= today`)
  /// secara idempoten (anti-duplikat) dan mengembalikan jumlah transaksi baru yang tercatat.
  Future<int> processRecurringTransactions(DateTime today);

  Future<UserSettingsModel> fetchUserSettings();
  Future<UserSettingsModel> updateMonthlyBudget(int monthlyBudget);

  // Fitur Tabungan (Celengan Target)
  Future<List<SavingsGoalModel>> fetchSavingsGoals();
  Future<SavingsGoalModel> saveSavingsGoal(SavingsGoalModel goal);
  Future<void> deleteSavingsGoal(String goalId);
  Future<List<SavingsEntryModel>> fetchSavingsEntries(String goalId);
  Future<SavingsGoalModel> recordSavingsEntry({
    required String goalId,
    required SavingsEntryType type,
    required int amount,
    String note = '',
    DateTime? date,
    String? linkedTransactionId,
  });
}
