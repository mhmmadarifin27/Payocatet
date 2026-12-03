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
import 'package:flutter_application_1/screens/splash_screen.dart';

void main() {
  testWidgets('Beranda Super-App PayoCatet tampil rapi dan input via CATAT berhasil', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MainApp(
        repository: LocalFinanceRepository(),
        useCloudAuth: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Saldo'), findsOneWidget);
    expect(find.text('Catat'), findsOneWidget);
    expect(find.text('Rutin'), findsOneWidget);
    expect(find.text('Kategori'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('CATAT'), findsOneWidget);

    // Kotak kategori mengambang berisi 8 tombol (7 kategori + Lihat Semua)
    expect(find.text('Makan'), findsOneWidget);
    expect(find.text('Ngopi'), findsOneWidget);
    expect(find.text('Transportasi'), findsOneWidget);
    expect(find.text('Belanja'), findsOneWidget);
    expect(find.text('Tagihan'), findsOneWidget);
    expect(find.text('Hiburan'), findsOneWidget);
    expect(find.text('Lainnya'), findsOneWidget);
    expect(find.text('Lihat Semua'), findsNWidgets(2));

    // Ketuk tombol bulat tengah CATAT
    await tester.tap(find.text('CATAT'));
    await tester.pumpAndSettle();

    expect(find.text('Catat Pengeluaran'), findsOneWidget);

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

    // Header menampilkan Saldo = Pemasukan - Pengeluaran serta ringkasan Masuk & Keluar
    expect(find.text('Rp 500.000'), findsOneWidget);
    expect(find.text('Masuk Rp 500 Rb'), findsOneWidget);
    expect(find.text('Keluar Rp 0'), findsOneWidget);

    final newEntry = find.text('Bonus proyek desain');
    await tester.scrollUntilVisible(
      newEntry,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(newEntry, findsOneWidget);
  });

  testWidgets('Navigasi 5 slot (Beranda, Aktivitas, Statistik, Saya) berfungsi mulus', (
    WidgetTester tester,
  ) async {
    final repo = LocalFinanceRepository();
    await repo.saveTransaction(
      TransactionModel(
        id: '',
        categoryId: DefaultCategories.expFoodId,
        type: TransactionType.expense,
        amount: 25000,
        note: 'Pempek & es kacang merah',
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

    // Pindah ke Aktivitas
    await tester.tap(find.text('Aktivitas'));
    await tester.pumpAndSettle();
    expect(find.text('Pempek & es kacang merah'), findsOneWidget);

    // Pindah ke Statistik
    await tester.tap(find.text('Statistik'));
    await tester.pumpAndSettle();
    expect(find.text('Total Bulan Ini'), findsOneWidget);
    expect(find.text('Rata-rata / Hari'), findsOneWidget);

    final breakdownTitle = find.text('Rincian Kategori');
    await tester.scrollUntilVisible(
      breakdownTitle,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(breakdownTitle, findsOneWidget);

    // Pindah ke Saya (Pengaturan)
    await tester.tap(find.text('Saya'));
    await tester.pumpAndSettle();
    expect(find.text('Budget Bulanan'), findsOneWidget);
    expect(find.text('Kelola Kategori'), findsOneWidget);
    expect(find.text('Transaksi Rutin'), findsOneWidget);

    await tester.tap(find.text('Kelola Kategori'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kategori Aktif'), findsOneWidget);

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
    await tester.tap(find.byType(Switch).first);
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

    // Buka dari aksi cepat Budget di Beranda lalu klik Batal
    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    // Buka lagi dan simpan nominal baru
    await tester.tap(find.text('Budget'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '3000000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    // Buka dari tab Saya lalu klik Batal
    await tester.tap(find.text('Saya'));
    await tester.pumpAndSettle();
    expect(find.text('Rp 3.000.000'), findsOneWidget);

    await tester.tap(find.text('Budget Bulanan'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('AuthScreen bersih tanpa tombol Google dan mendukung toggle Daftar', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(isCloudEnabled: false),
        child: const MaterialApp(home: AuthScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsOneWidget);
    expect(find.textContaining('Google'), findsNothing);

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();
    expect(find.text('Nama Lengkap'), findsOneWidget);
  });

  testWidgets(
    'SplashScreen animasi maskot tampil lebih dulu lalu mengarah ke Dashboard atau Login',
    (WidgetTester tester) async {
      // 1. Skenario sudah login -> Splash tampil dulu lalu masuk Dashboard
      await tester.pumpWidget(
        MainApp(
          repository: LocalFinanceRepository(),
          useCloudAuth: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.text('Halo! Payo Catet!'), findsOneWidget);

      // Pertengahan animasi: maskot melompat berganti ke pose siap mencatat
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('Siap catat hari ini!'), findsOneWidget);

      // Setelah animasi selesai -> otomatis masuk Dashboard
      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text('CATAT'), findsOneWidget);

      // 2. Skenario belum login -> Splash tampil dulu lalu masuk AuthScreen (Login)
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthProvider(isCloudEnabled: false),
          child: const MaterialApp(
            home: SplashGate(
              child: AuthScreen(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(SplashScreen), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text('Masuk'), findsOneWidget);

      // 3. Ketuk layar splash setelah fase masuk langsung melewati splash
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthProvider(isCloudEnabled: false),
          child: const MaterialApp(
            home: SplashGate(
              key: ValueKey('skip_splash_gate'),
              child: AuthScreen(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(SplashScreen), findsOneWidget);

      await tester.tap(find.byType(SplashScreen));
      await tester.pumpAndSettle();
      expect(find.byType(SplashScreen), findsNothing);
      expect(find.text('Masuk'), findsOneWidget);
    },
  );

  testWidgets(
    'Fitur Tabungan dapat diakses dari Beranda, buat target, setor, dan tarik dana',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MainApp(
          repository: LocalFinanceRepository(),
          useCloudAuth: false,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // Scroll ke kartu Tabungan Saya di Beranda dan buka halaman Tabungan
      final savingsCard = find.text('Tabungan Saya');
      await tester.scrollUntilVisible(
        savingsCard,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(savingsCard, findsOneWidget);

      await tester.tap(savingsCard);
      await tester.pumpAndSettle();

      expect(find.text('Belum ada target tabungan'), findsOneWidget);

      // Buat target pertama
      await tester.tap(find.text('Buat Target Pertama'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Target'),
        'Dana Darurat',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Target Nominal'),
        '100000',
      );
      await tester.pump();

      final saveGoalBtn = find.text('Simpan Target');
      await tester.ensureVisible(saveGoalBtn);
      await tester.tap(saveGoalBtn);
      await tester.pumpAndSettle();

      expect(find.text('Dana Darurat'), findsOneWidget);
      expect(find.text('0%'), findsNWidgets(2));

      // Setor Rp 50.000 lewat tombol nominal cepat
      await tester.tap(find.text('Setor'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+50rb'));
      await tester.pump();

      final saveDepositBtn = find.text('Simpan Setoran');
      await tester.ensureVisible(saveDepositBtn);
      await tester.tap(saveDepositBtn);
      await tester.pumpAndSettle();

      expect(find.text('50%'), findsNWidgets(2));
      expect(find.text('Rp 50.000'), findsNWidgets(2));

      // Tarik Rp 20.000
      await tester.tap(find.text('Tarik'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+20rb'));
      await tester.pump();

      final withdrawBtn = find.text('Tarik Tabungan');
      await tester.ensureVisible(withdrawBtn);
      await tester.tap(withdrawBtn);
      await tester.pumpAndSettle();

      expect(find.text('30%'), findsNWidgets(2));
      expect(find.text('Rp 30.000'), findsNWidgets(2));
    },
  );
}
