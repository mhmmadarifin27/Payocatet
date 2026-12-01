import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/core/constants/default_categories.dart';
import 'package:flutter_application_1/core/utils/formatters.dart';
import 'package:flutter_application_1/core/utils/recurring_date_helper.dart';
import 'package:flutter_application_1/models/category_model.dart';
import 'package:flutter_application_1/models/recurring_model.dart';
import 'package:flutter_application_1/models/transaction_model.dart';
import 'package:flutter_application_1/models/transaction_type.dart';
import 'package:flutter_application_1/repositories/finance_repository.dart';
import 'package:flutter_application_1/repositories/local_finance_repository.dart';

void main() {
  group('Formatters', () {
    test('format Rupiah positif, negatif, dan bertanda', () {
      expect(Formatters.rupiah(0), 'Rp 0');
      expect(Formatters.rupiah(25000), 'Rp 25.000');
      expect(Formatters.rupiah(1500000), 'Rp 1.500.000');
      expect(Formatters.rupiah(25000, showSign: true), '+Rp 25.000');
      expect(Formatters.rupiah(-45000, showSign: true), '-Rp 45.000');
    });

    test('parseAmount mengekstrak angka dari string terformat', () {
      expect(Formatters.parseAmount('25.000'), 25000);
      expect(Formatters.parseAmount('Rp 1.250.000'), 1250000);
      expect(Formatters.parseAmount(''), 0);
    });

    test('warna progress budget sesuai ambang batas PRD', () {
      expect(AppColors.budgetProgressColor(0.5), AppColors.budgetSafe);
      expect(AppColors.budgetProgressColor(0.74), AppColors.budgetSafe);
      expect(AppColors.budgetProgressColor(0.75), AppColors.budgetWarning);
      expect(AppColors.budgetProgressColor(0.99), AppColors.budgetWarning);
      expect(AppColors.budgetProgressColor(1.0), AppColors.budgetDanger);
      expect(AppColors.budgetProgressColor(1.3), AppColors.budgetDanger);
    });
  });

  group('RecurringDateHelper', () {
    test('menjaga anchor day akhir bulan tanpa date drift (31 Jan -> 28 Feb -> 31 Mar)', () {
      final start = DateTime(2026, 1, 31);
      final feb = RecurringDateHelper.advanceDate(
        startDate: start,
        currentRun: start,
        frequency: RecurringFrequency.monthly,
      );
      expect(feb, DateTime(2026, 2, 28));

      final mar = RecurringDateHelper.advanceDate(
        startDate: start,
        currentRun: feb,
        frequency: RecurringFrequency.monthly,
      );
      expect(mar, DateTime(2026, 3, 31));

      final apr = RecurringDateHelper.advanceDate(
        startDate: start,
        currentRun: mar,
        frequency: RecurringFrequency.monthly,
      );
      expect(apr, DateTime(2026, 4, 30));
    });

    test('menangani tahun kabisat pada jadwal tahunan', () {
      final start = DateTime(2024, 2, 29);
      final y2025 = RecurringDateHelper.advanceDate(
        startDate: start,
        currentRun: start,
        frequency: RecurringFrequency.yearly,
      );
      expect(y2025, DateTime(2025, 2, 28));

      var cur = y2025;
      for (var i = 0; i < 3; i++) {
        cur = RecurringDateHelper.advanceDate(
          startDate: start,
          currentRun: cur,
          frequency: RecurringFrequency.yearly,
        );
      }
      expect(cur, DateTime(2028, 2, 29));
    });
  });

  group('LocalFinanceRepository', () {
    test('catch-up transaksi berulang otomatis tepat sekali tanpa duplikasi', () async {
      final repo = LocalFinanceRepository();
      final today = DateTime(2026, 12, 10);
      final start = DateTime(2026, 12, 8);

      await repo.saveRecurringTransaction(
        RecurringTransaction(
          id: '',
          categoryId: DefaultCategories.expCoffeeId,
          type: TransactionType.expense,
          amount: 20000,
          note: 'Kopi harian',
          paymentMethod: 'QRIS / E-Wallet',
          frequency: RecurringFrequency.daily,
          startDate: start,
          nextRunDate: start,
          isActive: true,
        ),
      );

      final firstRun = await repo.processRecurringTransactions(today);
      expect(firstRun, 3); // 8, 9, 10 Des

      // Panggilan kedua di hari yang sama tidak boleh menghasilkan duplikat
      final secondRun = await repo.processRecurringTransactions(today);
      expect(secondRun, 0);

      final txs = await repo.fetchTransactionsForMonth(2026, 12);
      expect(txs.length, 3);

      final updatedRec = (await repo.fetchRecurringTransactions()).first;
      expect(updatedRec.nextRunDate, DateTime(2026, 12, 11));
    });

    test('soft delete kategori yang sudah dipakai & hapus permanen yang belum dipakai', () async {
      final repo = LocalFinanceRepository();

      final unused = await repo.saveCategory(
        const CategoryModel(
          id: '',
          name: 'Hobi Baru',
          type: TransactionType.expense,
          iconKey: 'pets',
          colorHex: '#0EA5E9',
        ),
      );

      final unusedOutcome = await repo.deleteOrArchiveCategory(unused.id);
      expect(unusedOutcome, CategoryDeleteOutcome.deleted);

      await repo.saveTransaction(
        TransactionModel(
          id: '',
          categoryId: DefaultCategories.expFoodId,
          type: TransactionType.expense,
          amount: 30000,
          note: 'Bakso',
          paymentMethod: 'Tunai',
          date: DateTime(2026, 12, 1),
        ),
      );

      final usedOutcome =
          await repo.deleteOrArchiveCategory(DefaultCategories.expFoodId);
      expect(usedOutcome, CategoryDeleteOutcome.archived);

      final categories = await repo.fetchCategories();
      final archived =
          categories.firstWhere((c) => c.id == DefaultCategories.expFoodId);
      expect(archived.isArchived, isTrue);

      await repo.restoreCategory(DefaultCategories.expFoodId);
      final restored = (await repo.fetchCategories())
          .firstWhere((c) => c.id == DefaultCategories.expFoodId);
      expect(restored.isArchived, isFalse);
    });
  });
}
