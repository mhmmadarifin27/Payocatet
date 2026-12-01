import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/core/constants/default_categories.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/transaction_model.dart';
import 'package:flutter_application_1/models/transaction_type.dart';
import 'package:flutter_application_1/providers/auth_provider.dart';
import 'package:flutter_application_1/repositories/local_finance_repository.dart';
import 'package:flutter_application_1/screens/auth_screen.dart';

void main() {
  testWidgets('Beranda PayoCatet tampil bersih dan mendukung input transaksi cepat', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MainApp(
        repository: LocalFinanceRepository(),
        useCloudAuth: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PayoCatet'), findsOneWidget);
    expect(find.text('Arus Kas Bulan Ini'), findsOneWidget);
    expect(find.text('Catat'), findsOneWidget);

    await tester.tap(find.text('Catat'));
    await tester.pumpAndSettle();

    expect(find.text('Catat Transaksi'), findsOneWidget);

    await tester.tap(find.text('Pemasukan').last);
    await tester.pumpAndSettle();

    final amountField = find.widgetWithText(TextFormField, 'Nominal');
    await tester.enterText(amountField, '500000');
    await tester.pump();
    expect(find.text('500.000'), findsOneWidget);

    final noteField =
        find.widgetWithText(TextFormField, 'Catatan singkat (opsional)');
    await tester.enterText(noteField, 'Bonus proyek desain');

    final submitBtn = find.text('Simpan Pemasukan');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    final newEntry = find.text('Bonus proyek desain');
    await tester.scrollUntilVisible(
      newEntry,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(newEntry, findsOneWidget);
  });

  testWidgets('Navigasi ke tab Statistik dan Pengaturan berfungsi mulus', (
    WidgetTester tester,
  ) async {
    final repo = LocalFinanceRepository();
    await repo.saveTransaction(
      TransactionModel(
        id: '',
        categoryId: DefaultCategories.expFoodId,
        type: TransactionType.expense,
        amount: 25000,
        note: 'Makan siang',
        paymentMethod: 'Tunai',
        date: DateTime.now(),
      ),
    );

    await tester.pumpWidget(
      MainApp(
        repository: repo,
        useCloudAuth: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Statistik'));
    await tester.pumpAndSettle();
    expect(find.text('Proporsi Pengeluaran'), findsOneWidget);

    final breakdownTitle = find.text('Rincian per Kategori');
    await tester.scrollUntilVisible(
      breakdownTitle,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(breakdownTitle, findsOneWidget);

    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Budget Bulanan'), findsOneWidget);
    expect(find.text('Kelola Kategori'), findsOneWidget);
    expect(find.text('Transaksi Rutin'), findsOneWidget);

    await tester.tap(find.text('Kelola Kategori'));
    await tester.pumpAndSettle();
    expect(find.text('Kategori Baru'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    final darkModeFinder = find.text('Mode Gelap');
    await tester.scrollUntilVisible(
      darkModeFinder,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Tema terang aktif'), findsOneWidget);
    await tester.tap(darkModeFinder);
    await tester.pumpAndSettle();
    expect(find.text('Tema gelap aktif'), findsOneWidget);
  });

  testWidgets('Dialog atur budget aman saat klik Batal maupun Simpan tanpa error', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MainApp(
        repository: LocalFinanceRepository(),
        useCloudAuth: false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Budget Pengeluaran'));
    await tester.pumpAndSettle();
    expect(find.text('Atur Budget Bulanan'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Atur Budget Bulanan'), findsNothing);

    await tester.tap(find.text('Budget Pengeluaran'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '3000000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Batas Rp 3.000.000'), findsOneWidget);

    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Budget Bulanan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Atur Budget Bulanan'), findsNothing);
  });

  testWidgets('AuthScreen menampilkan tombol Google dan toggle Masuk/Daftar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(isCloudEnabled: false),
        child: const MaterialApp(home: AuthScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PayoCatet'), findsOneWidget);
    expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
    expect(find.text('Masuk ke PayoCatet'), findsOneWidget);

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Nama Lengkap'), findsOneWidget);
    expect(find.text('Daftar & Mulai Mencatat'), findsOneWidget);
  });
}
