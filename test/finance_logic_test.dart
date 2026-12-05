import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/core/constants/default_categories.dart';
import 'package:flutter_application_1/core/constants/payment_methods.dart';
import 'package:flutter_application_1/core/utils/formatters.dart';
import 'package:flutter_application_1/core/utils/receipt_parser.dart';
import 'package:flutter_application_1/core/utils/recurring_date_helper.dart';
import 'package:flutter_application_1/models/app_notification_item.dart';
import 'package:flutter_application_1/models/category_model.dart';
import 'package:flutter_application_1/models/notification_settings.dart';
import 'package:flutter_application_1/models/recurring_model.dart';
import 'package:flutter_application_1/models/savings_entry_model.dart';
import 'package:flutter_application_1/models/savings_goal_model.dart';
import 'package:flutter_application_1/models/transaction_model.dart';
import 'package:flutter_application_1/models/transaction_type.dart';
import 'package:flutter_application_1/providers/finance_provider.dart';
import 'package:flutter_application_1/repositories/finance_repository.dart';
import 'package:flutter_application_1/repositories/local_finance_repository.dart';
import 'package:flutter_application_1/services/notification_service.dart';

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

    test('transactionTimestampId & fullDateTimeId memformat tanggal dan jam otomatis', () {
      final txDate = DateTime(2026, 12, 3);
      final createdAt = DateTime(2026, 12, 3, 19, 9);
      expect(
        Formatters.transactionTimestampId(txDate, createdAt),
        '03 Des 2026 • 19:09',
      );
      expect(
        Formatters.fullDateTimeId(txDate, createdAt),
        'Kamis, 03 Des 2026 • 19:09',
      );
      expect(
        Formatters.transactionTimestampId(txDate, null),
        '03 Des 2026',
      );
    });
  });

  group('ReceiptParser (Scan Nota)', () {
    final defaultExpenses = DefaultCategories.createDefaults()
        .where((c) => c.type == TransactionType.expense)
        .toList();
    final refNow = DateTime(2026, 12, 5);

    test('membaca struk minimarket Indomaret (GRAND TOTAL, tanggal, tunai, kategori Belanja)', () {
      const sample = '''
INDOMARET POINT SUDIRMAN
Jl. Jenderal Sudirman No 12
03/12/2026 19:09
AQUA 600ML           4.500
ROTI TAWAR          18.000
SUSU UHT 1L         25.000
SUBTOTAL            47.500
GRAND TOTAL     Rp 47.500
TUNAI               50.000
KEMBALI              2.500
''';
      final result = ReceiptParser.parse(
        sample,
        activeExpenseCategories: defaultExpenses,
        referenceNow: refNow,
      );

      expect(result.hasUsefulData, isTrue);
      expect(result.totalAmount, 47500);
      expect(result.merchantName, 'Indomaret Point Sudirman');
      expect(result.date, DateTime(2026, 12, 3));
      expect(result.suggestedPaymentMethod, PaymentMethods.cash);
      expect(result.suggestedCategoryId, DefaultCategories.expShoppingId);
    });

    test('membaca struk kopi dengan desimal ,00 dan metode QRIS', () {
      const sample = '''
Kopi Kenangan
Tanggal: 2026-12-03
Kopi Kenangan Mantan (L)   28.000,00
Roti Coklat                10.000,00
TOTAL                      38.000,00
Pembayaran: QRIS GoPay
''';
      final result = ReceiptParser.parse(
        sample,
        activeExpenseCategories: defaultExpenses,
        referenceNow: refNow,
      );

      expect(result.totalAmount, 38000);
      expect(result.merchantName, 'Kopi Kenangan');
      expect(result.date, DateTime(2026, 12, 3));
      expect(result.suggestedPaymentMethod, PaymentMethods.qris);
      expect(result.suggestedCategoryId, DefaultCategories.expCoffeeId);
    });

    test('membaca bukti tagihan 2-baris TOTAL dan merchant PT INDOSAT Tbk', () {
      const sample = '''
BUKTI TRANSAKSI
PT INDOSAT Tbk
03 Des 2026 19:09
Transfer BCA
TOTAL
Rp125.000
''';
      final result = ReceiptParser.parse(
        sample,
        activeExpenseCategories: defaultExpenses,
        referenceNow: refNow,
      );

      expect(result.totalAmount, 125000);
      expect(result.merchantName, 'PT INDOSAT Tbk');
      expect(result.date, DateTime(2026, 12, 3));
      expect(result.suggestedPaymentMethod, PaymentMethods.transfer);
      expect(result.suggestedCategoryId, DefaultCategories.expBillsId);
    });

    test('tidak salah melewati nama toko yang diawali huruf Wa atau No', () {
      const sample = '''
Warung Makan Sederhana
Nasi Rendang       25.000
Total Bayar        25.000
''';
      final result = ReceiptParser.parse(
        sample,
        activeExpenseCategories: defaultExpenses,
        referenceNow: refNow,
      );

      expect(result.merchantName, 'Warung Makan Sederhana');
      expect(result.totalAmount, 25000);
      expect(result.suggestedCategoryId, DefaultCategories.expFoodId);
    });

    test('rekonstruksi baris 2D ML Kit menyatukan kolom kiri dan kanan yang terpisah blok', () {
      // Simulasi output ML Kit yang memecah label kiri & angka kanan jadi 2 blok terpisah
      final spans = <ReceiptTextSpan>[
        const ReceiptTextSpan(
          text: 'PT. SUMBER ALFARIA TRIJAYA TBK',
          left: 20,
          top: 10,
          right: 360,
          bottom: 32,
        ),
        const ReceiptTextSpan(
          text: '03/12/2026 14:22',
          left: 20,
          top: 42,
          right: 200,
          bottom: 62,
        ),
        // Blok kiri (label)
        const ReceiptTextSpan(
          text: 'SUBTOTAL',
          left: 20,
          top: 120,
          right: 120,
          bottom: 142,
        ),
        const ReceiptTextSpan(
          text: 'TOTAL BELANJA',
          left: 20,
          top: 152,
          right: 160,
          bottom: 174,
        ),
        const ReceiptTextSpan(
          text: 'TUNAI',
          left: 20,
          top: 184,
          right: 100,
          bottom: 206,
        ),
        const ReceiptTextSpan(
          text: 'KEMBALI',
          left: 20,
          top: 216,
          right: 110,
          bottom: 238,
        ),
        // Blok kanan (angka) dikirim di urutan terpisah
        const ReceiptTextSpan(
          text: '45.000',
          left: 280,
          top: 121,
          right: 360,
          bottom: 143,
        ),
        const ReceiptTextSpan(
          text: '47.500',
          left: 280,
          top: 153,
          right: 360,
          bottom: 175,
        ),
        const ReceiptTextSpan(
          text: '50.000',
          left: 280,
          top: 185,
          right: 360,
          bottom: 207,
        ),
        const ReceiptTextSpan(
          text: '2.500',
          left: 290,
          top: 217,
          right: 360,
          bottom: 239,
        ),
      ];

      final result = ReceiptParser.parseSpans(
        spans,
        activeExpenseCategories: defaultExpenses,
        referenceNow: refNow,
      );

      expect(result.merchantName, 'Alfamart');
      expect(result.totalAmount, 47500);
      expect(result.mathVerified, isTrue);
      expect(result.confidence, ReceiptScanConfidence.high);
      expect(result.suggestedCategoryId, DefaultCategories.expShoppingId);
      expect(result.amountCandidates, contains(47500));
    });

    test('memperbaiki typo OCR (O->0, akhiran ,-, spasi ribuan) & mengabaikan TOTAL HEMAT/ITEM', () {
      const sample = '''
PT. INDOMARCO PRISMATAMA
TOTAL ITEM   3
TOTAL HEMAT  5.000
HARGA JUAL   Rp 47.5OO,-
TUNAI        Rp 50 000
''';
      final result = ReceiptParser.parse(
        sample,
        activeExpenseCategories: defaultExpenses,
        referenceNow: refNow,
      );

      expect(result.merchantName, 'Indomaret');
      expect(result.totalAmount, 47500);
      expect(result.suggestedCategoryId, DefaultCategories.expShoppingId);
    });

    test('memulihkan total asli lewat rumus Tunai - Kembalian saat tulisan TOTAL buram', () {
      const sample = '''
Warteg Bahari
Ayam Goreng      20.000
Es Teh            5.000
T0T#L            buram
TUNAI           100.000
KEMBALI          32.500
''';
      final result = ReceiptParser.parse(
        sample,
        activeExpenseCategories: defaultExpenses,
        referenceNow: refNow,
      );

      // 100.000 - 32.500 = 67.500 (TIDAK salah mengambil 100.000 uang tunai!)
      expect(result.totalAmount, 67500);
      expect(result.mathVerified, isTrue);
      expect(result.confidence, ReceiptScanConfidence.high);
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

    test('kategori default Pengeluaran dan Pemasukan sama banyak (12 & 12) dan Lainnya di akhir', () {
      final defaults = DefaultCategories.createDefaults();
      final expenses =
          defaults.where((c) => c.type == TransactionType.expense).toList();
      final incomes =
          defaults.where((c) => c.type == TransactionType.income).toList();

      expect(expenses.length, 12);
      expect(incomes.length, 12);
      expect(expenses.last.name, 'Lainnya');
      expect(incomes.last.name, 'Pemasukan Lainnya');
    });
  });

  group('Savings Goals (Tabungan)', () {
    test('hitung progress, sisa nominal, dan saran setor harian', () {
      final goal = SavingsGoalModel(
        id: 'g1',
        name: 'Dana Darurat',
        targetAmount: 100000,
        currentAmount: 25000,
        deadline: DateTime(2026, 12, 10),
      );

      expect(goal.progressRatio, 0.25);
      expect(goal.progressPercent, 25);
      expect(goal.remainingAmount, 75000);
      // 6 Des..10 Des = 5 hari inklusif -> 75.000 / 5 = 15.000/hari
      expect(
        goal.recommendedDailyDeposit(referenceNow: DateTime(2026, 12, 6)),
        15000,
      );
    });

    test('setor, tarik, status tercapai 100%, dan blokir tarik melebihi saldo', () async {
      final repo = LocalFinanceRepository();
      final created = await repo.saveSavingsGoal(
        const SavingsGoalModel(
          id: '',
          name: 'Beli Sepatu',
          targetAmount: 100000,
        ),
      );
      expect(created.currentAmount, 0);
      expect(created.isCompleted, isFalse);

      // Penarikan melebihi saldo harus ditolak
      expect(
        () => repo.recordSavingsEntry(
          goalId: created.id,
          type: SavingsEntryType.withdraw,
          amount: 10000,
        ),
        throwsStateError,
      );

      // Setor mencapai target -> otomatis tercapai
      final reached = await repo.recordSavingsEntry(
        goalId: created.id,
        type: SavingsEntryType.deposit,
        amount: 100000,
        note: 'Uang harian',
      );
      expect(reached.currentAmount, 100000);
      expect(reached.isCompleted, isTrue);

      // Tarik sebagian -> tidak lagi 100%
      final withdrawn = await repo.recordSavingsEntry(
        goalId: created.id,
        type: SavingsEntryType.withdraw,
        amount: 30000,
        note: 'Keperluan mendadak',
      );
      expect(withdrawn.currentAmount, 70000);
      expect(withdrawn.isCompleted, isFalse);

      final entries = await repo.fetchSavingsEntries(created.id);
      expect(entries.length, 2);
    });

    test('FinanceProvider menyinkronkan setor/tarik tabungan ke arus kas & reset sesi', () async {
      final repo = LocalFinanceRepository();
      final provider = FinanceProvider(repository: repo);
      await provider.initialize();

      // Catat pemasukan uang harian Rp 100.000
      await provider.saveTransaction(
        TransactionModel(
          id: '',
          categoryId: DefaultCategories.incSalaryId,
          type: TransactionType.income,
          amount: 100000,
          note: 'Uang harian',
          paymentMethod: 'Tunai',
          date: DateTime.now(),
        ),
      );
      expect(provider.netBalanceMonth, 100000);

      final goal = await provider.saveSavingsGoal(
        const SavingsGoalModel(
          id: '',
          name: 'Dana Darurat',
          targetAmount: 200000,
        ),
      );

      // Setor Rp 40.000 terhubung arus kas -> saldo utama berkurang jadi Rp 60.000
      final afterDeposit = await provider.recordSavingsEntry(
        goal: goal,
        type: SavingsEntryType.deposit,
        amount: 40000,
        syncWithCashflow: true,
      );
      expect(afterDeposit.currentAmount, 40000);
      expect(provider.totalSavingsAmount, 40000);
      expect(provider.netBalanceMonth, 60000);

      // Tarik Rp 15.000 terhubung arus kas -> saldo utama bertambah jadi Rp 75.000
      final afterWithdraw = await provider.recordSavingsEntry(
        goal: afterDeposit,
        type: SavingsEntryType.withdraw,
        amount: 15000,
        syncWithCashflow: true,
      );
      expect(afterWithdraw.currentAmount, 25000);
      expect(provider.totalSavingsAmount, 25000);
      expect(provider.netBalanceMonth, 75000);

      provider.resetSessionData();
      expect(provider.savingsGoals, isEmpty);
      expect(provider.totalSavingsAmount, 0);
    });
  });

  group('Notifikasi & Pengingat Lokal', () {
    test('NotificationSettings serialisasi JSON & ringkasan status akurat', () {
      const defaults = NotificationSettings();
      expect(defaults.anyEnabled, isFalse);
      expect(defaults.summaryLabel, 'Nonaktif');
      expect(defaults.formattedDailyTime, '20:00');

      final updated = defaults.copyWith(
        dailyReminderEnabled: true,
        dailyHour: 19,
        dailyMinute: 30,
        recurringReminderEnabled: true,
        savingsReminderEnabled: true,
        savingsWeeklyDay: DateTime.friday,
      );
      final restored =
          NotificationSettings.fromJsonString(updated.toJsonString());

      expect(restored.dailyReminderEnabled, isTrue);
      expect(restored.formattedDailyTime, '19:30');
      expect(restored.recurringReminderEnabled, isTrue);
      expect(restored.savingsReminderEnabled, isTrue);
      expect(restored.savingsWeeklyDay, DateTime.friday);
      expect(restored.savingsWeeklyDayLabel, 'Jumat');
      expect(restored.summaryLabel, 'Aktif • 19:30 (+2)');
    });

    test(
      'NotificationScheduleCalculator menjadwalkan Harian, H-1 Rutin, dan H-3 Tabungan dengan benar',
      () {
        final now = DateTime(2026, 5, 10, 14, 0); // Minggu 14:00

        // Harian jam 20:00 -> hari ini jam 20:00; jam 08:00 -> besok jam 08:00
        expect(
          NotificationScheduleCalculator.nextDailyOccurrence(
            hour: 20,
            minute: 0,
            now: now,
          ),
          DateTime(2026, 5, 10, 20, 0),
        );
        expect(
          NotificationScheduleCalculator.nextDailyOccurrence(
            hour: 8,
            minute: 0,
            now: now,
          ),
          DateTime(2026, 5, 11, 8, 0),
        );

        final specs = NotificationScheduleCalculator.buildAllSpecs(
          settings: const NotificationSettings(
            dailyReminderEnabled: true,
            dailyHour: 20,
            dailyMinute: 0,
            recurringReminderEnabled: true,
            savingsReminderEnabled: true,
            savingsWeeklyDay: DateTime.sunday,
          ),
          recurringItems: [
            RecurringTransaction(
              id: 'r1',
              categoryId: DefaultCategories.expBillsId,
              type: TransactionType.expense,
              amount: 150000,
              note: 'Paket Internet',
              paymentMethod: 'Transfer Bank',
              frequency: RecurringFrequency.monthly,
              startDate: DateTime(2026, 1, 15),
              nextRunDate: DateTime(2026, 5, 15),
              isActive: true,
            ),
            RecurringTransaction(
              id: 'r2',
              categoryId: DefaultCategories.expBillsId,
              type: TransactionType.expense,
              amount: 50000,
              note: 'Nonaktif',
              paymentMethod: 'Tunai',
              frequency: RecurringFrequency.monthly,
              startDate: DateTime(2026, 1, 15),
              nextRunDate: DateTime(2026, 5, 16),
              isActive: false,
            ),
          ],
          categoryNames: const {DefaultCategories.expBillsId: 'Tagihan'},
          savingsGoals: [
            SavingsGoalModel(
              id: 's1',
              name: 'Laptop Kerja',
              targetAmount: 1000000,
              currentAmount: 550000,
              deadline: DateTime(2026, 5, 20),
            ),
            SavingsGoalModel(
              id: 's2',
              name: 'Sudah Tercapai',
              targetAmount: 500000,
              currentAmount: 500000,
              deadline: DateTime(2026, 5, 18),
              isCompleted: true,
            ),
          ],
          now: now,
        );

        // 1 Harian + 1 H-1 Rutin aktif + 1 Mingguan Tabungan + 1 H-3 Deadline Tabungan = 4
        expect(specs.length, 4);
        final recurringSpec = specs.firstWhere(
          (s) => s.channelId == PayoNotificationChannels.recurringId,
        );
        expect(recurringSpec.scheduledAt, DateTime(2026, 5, 14, 9, 0));
        expect(recurringSpec.body, contains('Paket Internet'));

        final deadlineSpec = specs.firstWhere(
          (s) => s.id == PayoNotificationIds.savingsDeadlineBase,
        );
        expect(deadlineSpec.scheduledAt, DateTime(2026, 5, 17, 9, 0));
        expect(deadlineSpec.body, contains('Rp 450.000'));
      },
    );

    test(
      'RealNotificationBuilder hanya membuat notifikasi dari data nyata tanpa data fiktif',
      () {
        final now = DateTime(2026, 5, 10, 10, 0);
        final sampleTxToday = TransactionModel(
          id: 'tx1',
          categoryId: DefaultCategories.expFoodId,
          type: TransactionType.expense,
          amount: 25000,
          note: 'Sarapan',
          paymentMethod: 'Tunai',
          date: now,
        );

        // Semua kondisi aman (sudah ada transaksi hari ini, tidak ada rutin/deadline) -> 0 notifikasi
        final emptyInbox = RealNotificationBuilder.build(
          hasFinanceInitialized: true,
          permissionGranted: true,
          settings: const NotificationSettings(),
          todayTransactions: [sampleTxToday],
          monthTransactions: [sampleTxToday],
          recurringItems: const [],
          categoryNames: const {},
          savingsGoals: const [],
          readIds: const {},
          now: now,
        );
        expect(emptyInbox, isEmpty);

        // Kondisi nyata: belum ada transaksi hari ini + tagihan rutin besok + target tabungan tercapai
        final activeInbox = RealNotificationBuilder.build(
          hasFinanceInitialized: true,
          permissionGranted: true,
          settings: const NotificationSettings(),
          todayTransactions: const [],
          monthTransactions: const [],
          recurringItems: [
            RecurringTransaction(
              id: 'r1',
              categoryId: DefaultCategories.expBillsId,
              type: TransactionType.expense,
              amount: 120000,
              note: 'Wi-Fi Kost',
              paymentMethod: 'QRIS',
              frequency: RecurringFrequency.monthly,
              startDate: DateTime(2026, 1, 11),
              nextRunDate: DateTime(2026, 5, 11),
              isActive: true,
            ),
          ],
          categoryNames: const {DefaultCategories.expBillsId: 'Tagihan'},
          savingsGoals: const [
            SavingsGoalModel(
              id: 'g1',
              name: 'Sepatu Baru',
              targetAmount: 500000,
              currentAmount: 500000,
              isCompleted: true,
            ),
          ],
          readIds: const {},
          now: now,
        );

        expect(activeInbox.length, 3);
        expect(
          activeInbox.any((n) => n.kind == AppNotificationKind.recurringDue && n.body.contains('Wi-Fi Kost')),
          isTrue,
        );
        expect(
          activeInbox.any((n) => n.kind == AppNotificationKind.savingsCompleted && n.title.contains('Sepatu Baru')),
          isTrue,
        );
        expect(
          activeInbox.any((n) => n.kind == AppNotificationKind.dailyReminder),
          isTrue,
        );
      },
    );
  });
}
