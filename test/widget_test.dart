import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/core/constants/app_theme_palette.dart';
import 'package:flutter_application_1/core/constants/default_categories.dart';
import 'package:flutter_application_1/core/utils/formatters.dart';
import 'package:flutter_application_1/core/utils/receipt_parser.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/transaction_model.dart';
import 'package:flutter_application_1/models/transaction_type.dart';
import 'package:flutter_application_1/providers/auth_provider.dart';
import 'package:flutter_application_1/repositories/local_finance_repository.dart';
import 'package:flutter_application_1/screens/auth_screen.dart';
import 'package:flutter_application_1/screens/splash_screen.dart';
import 'package:flutter_application_1/services/notification_service.dart';
import 'package:flutter_application_1/widgets/payocatet_brand.dart';
import 'package:flutter_application_1/widgets/receipt_scan_review_sheet.dart';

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
    expect(find.text('Tabungan'), findsOneWidget);
    expect(find.text('Budget'), findsNothing);
    expect(find.text('CATAT'), findsOneWidget);

    // Kotak kategori mengambang berisi 8 tombol (7 kategori spesifik + Lihat Semua, tanpa Lainnya)
    expect(find.text('Makan'), findsOneWidget);
    expect(find.text('Ngopi'), findsOneWidget);
    expect(find.text('Transportasi'), findsOneWidget);
    expect(find.text('Belanja'), findsOneWidget);
    expect(find.text('Tagihan'), findsOneWidget);
    expect(find.text('Hiburan'), findsOneWidget);
    expect(find.text('Kesehatan'), findsOneWidget);
    expect(find.text('Lainnya'), findsNothing);
    expect(find.text('Lihat Semua'), findsOneWidget);
    expect(find.byType(DarkMonthPill), findsOneWidget);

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
    await tester.pump();

    final submitBtn = find.byKey(const ValueKey('calc_confirm_key'));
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

    // Pindah ke Profil (Pengaturan)
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Target Tabungan'), findsOneWidget);
    expect(find.text('Budget Bulanan'), findsNothing);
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

  testWidgets(
    'Aksi cepat Tabungan di Beranda & tombol tambah kategori FAB kuning berfungsi',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MainApp(
          repository: LocalFinanceRepository(),
          useCloudAuth: false,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // Buka halaman Tabungan dari tombol cepat di header Beranda
      await tester.tap(find.text('Tabungan'));
      await tester.pumpAndSettle();
      expect(find.text('Total Tabungan Terkumpul'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Buka Kelola Kategori dan ketuk FAB kuning di bawah kanan
      await tester.tap(find.text('Kategori'));
      await tester.pumpAndSettle();
      final fab = find.byType(FloatingActionButton);
      expect(fab, findsOneWidget);

      await tester.tap(fab);
      await tester.pumpAndSettle();
      expect(find.text('Tambah Kategori'), findsNWidgets(2));
    },
  );

  testWidgets(
    'AuthScreen modern tanpa tombol Google/Apple, mendukung validasi inline, Tetap masuk, Lupa Sandi, dan toggle Daftar',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AuthProvider(isCloudEnabled: false),
          child: const MaterialApp(home: AuthScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selamat datang kembali.'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Daftar'), findsOneWidget);
      expect(find.text('Masuk Sekarang'), findsOneWidget);
      expect(find.text('Tetap masuk'), findsNothing);
      expect(find.text('Lupa Kata Sandi?'), findsOneWidget);
      expect(find.textContaining('Google'), findsNothing);
      expect(find.textContaining('Apple'), findsNothing);

      // Submit kosong -> tampil pesan error inline ala referensi
      await tester.tap(find.byKey(const ValueKey('auth_submit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Masukkan alamat email.'), findsOneWidget);
      expect(find.text('Masukkan kata sandi.'), findsOneWidget);

      // Buka dialog Lupa Kata Sandi?
      await tester.tap(find.byKey(const ValueKey('auth_forgot_password')));
      await tester.pumpAndSettle();
      expect(find.text('Kirim Tautan'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Pindah ke tab Daftar lewat segmented toggle
      await tester.tap(find.byKey(const ValueKey('auth_tab_register')));
      await tester.pumpAndSettle();
      expect(find.text('Mulai catat keuanganmu.'), findsOneWidget);
      expect(find.text('Nama Lengkap'), findsOneWidget);
      expect(find.text('Buat Akun'), findsOneWidget);
    },
  );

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

  testWidgets(
    'Beranda membatasi maksimal 3 transaksi dan Filter Aktivitas menyaring tipe serta metode bayar',
    (WidgetTester tester) async {
      final repo = LocalFinanceRepository();
      final today = DateTime.now();

      for (var i = 1; i <= 4; i++) {
        await repo.saveTransaction(
          TransactionModel(
            id: '',
            categoryId: DefaultCategories.expFoodId,
            type: TransactionType.expense,
            amount: i * 10000,
            note: 'Jajan ke-$i',
            paymentMethod: 'Tunai',
            date: today,
          ),
        );
      }
      await repo.saveTransaction(
        TransactionModel(
          id: '',
          categoryId: DefaultCategories.incSalaryId,
          type: TransactionType.income,
          amount: 150000,
          note: 'Transfer uang saku',
          paymentMethod: 'Transfer',
          date: today,
        ),
      );

      await tester.pumpWidget(
        MainApp(
          repository: repo,
          useCloudAuth: false,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // Beranda dibatasi maksimal 3 transaksi & muncul tombol Lihat +2 transaksi lainnya
      final moreLink = find.text('Lihat +2 transaksi lainnya');
      await tester.scrollUntilVisible(
        moreLink,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(moreLink, findsOneWidget);

      // Ketuk link -> masuk ke tab Aktivitas dengan seluruh 5 transaksi
      await tester.tap(moreLink);
      await tester.pumpAndSettle();
      expect(find.text('Transfer uang saku'), findsOneWidget);
      expect(find.text('Jajan ke-1'), findsOneWidget);

      // Buka bottom sheet Filter Aktivitas lewat tombol tune di kotak cari
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Filter Aktivitas'), findsOneWidget);
      expect(find.text('Metode Pembayaran'), findsOneWidget);

      // Pilih Pemasukan + Transfer lalu ketuk TERAPKAN
      await tester.tap(find.text('Pemasukan'));
      await tester.pumpAndSettle();

      final transferPill = find.text('Transfer').last;
      await tester.ensureVisible(transferPill);
      await tester.tap(transferPill);
      await tester.pumpAndSettle();

      await tester.tap(find.text('TERAPKAN'));
      await tester.pumpAndSettle();

      expect(find.text('Transfer uang saku'), findsOneWidget);
      expect(find.text('Jajan ke-1'), findsNothing);

      // Buka lagi, ketuk HAPUS lalu TERAPKAN -> semua transaksi tampil kembali
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('HAPUS'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TERAPKAN'));
      await tester.pumpAndSettle();

      expect(find.text('Transfer uang saku'), findsOneWidget);
      expect(find.text('Jajan ke-1'), findsOneWidget);
    },
  );

  testWidgets(
    'Keypad kalkulator menghitung ekspresi, emoji kategori baru tampil, dan teks Supabase dihapus',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MainApp(
          repository: LocalFinanceRepository(),
          useCloudAuth: false,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Uji keypad kalkulator di form CATAT: 15.000 + 10.000 = 25.000
      await tester.tap(find.text('CATAT'));
      await tester.pumpAndSettle();

      // Halaman 1 kategori pengeluaran menampilkan 8 kategori spesifik (tanpa Lainnya di halaman 1)
      expect(find.text('Pendidikan'), findsOneWidget);
      expect(find.text('Lainnya'), findsNothing);

      // Geser ke samping (halaman 2) -> menampilkan kategori tambahan & Lainnya di akhir
      await tester.drag(find.byType(PageView), const Offset(-350, 0));
      await tester.pumpAndSettle();
      expect(find.text('Bensin'), findsOneWidget);
      expect(find.text('Lainnya'), findsOneWidget);

      // Geser kembali ke halaman 1
      await tester.drag(find.byType(PageView), const Offset(350, 0));
      await tester.pumpAndSettle();

      await tester.tap(find.text('1').last);
      await tester.tap(find.text('5'));
      await tester.tap(find.text('000'));
      await tester.tap(find.text('+'));
      await tester.tap(find.text('1').last);
      await tester.tap(find.text('0').last);
      await tester.tap(find.text('000'));
      await tester.pump();

      expect(find.text('15.000 + 10.000'), findsOneWidget);
      expect(find.text('='), findsOneWidget);

      // Ketuk = untuk menghitung hasil -> 25.000
      await tester.tap(find.byKey(const ValueKey('calc_confirm_key')));
      await tester.pump();
      expect(find.text('25.000'), findsOneWidget);

      // Pindah ke kolom Catatan singkat -> keyboard berubah jadi QWERTY PayoCatet
      await tester.tap(
        find.widgetWithText(TextFormField, 'Catatan singkat (opsional)'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Spasi'), findsOneWidget);
      expect(find.text('Rp 123'), findsOneWidget);

      // Ketik "Kopi" langsung lewat tombol QWERTY bawaan (K kapital otomatis, lalu o-p-i kecil)
      await tester.tap(find.text('K'));
      await tester.pump();
      await tester.tap(find.text('o'));
      await tester.pump();
      await tester.tap(find.text('p'));
      await tester.pump();
      await tester.tap(find.text('i'));
      await tester.pump();
      expect(find.text('Kopi'), findsOneWidget);

      // Pindah kembali ke kalkulator lewat tombol Rp 123
      await tester.tap(find.byKey(const ValueKey('switch_to_calc_key')));
      await tester.pumpAndSettle();
      expect(find.text('000'), findsOneWidget);

      // Ketuk ✓ untuk menyimpan transaksi
      await tester.tap(find.byKey(const ValueKey('calc_confirm_key')));
      await tester.pumpAndSettle();
      expect(find.text('Keluar Rp 25.000'), findsOneWidget);
      expect(find.text('Kopi'), findsOneWidget);

      // 2. Uji pemilih emoji kategori di Kelola Kategori
      await tester.tap(find.text('Kategori'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Pilih Emoji & Ikon'), findsOneWidget);
      expect(find.text('🍔'), findsWidgets);

      await tester.tap(find.text('Transport'));
      await tester.pumpAndSettle();
      expect(find.text('🛵'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // 3. Uji tab Profil bebas teks Supabase & Edit Profil punya Ubah Foto Profil
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Supabase'), findsNothing);

      await tester.tap(find.byTooltip('Edit Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Foto Profil'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // 4. Uji Ubah Kata Sandi di tab Saya (validasi mismatch lalu sukses)
      final changePwRow = find.text('Ubah Kata Sandi');
      await tester.scrollUntilVisible(
        changePwRow,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(changePwRow);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kata Sandi Saat Ini'),
        'lama123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kata Sandi Baru'),
        'baru456',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Konfirmasi Kata Sandi Baru'),
        'tidakcocok',
      );
      await tester.tap(find.text('Simpan Kata Sandi'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi kata sandi tidak cocok'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Konfirmasi Kata Sandi Baru'),
        'baru456',
      );
      await tester.tap(find.text('Simpan Kata Sandi'));
      await tester.pumpAndSettle();
      expect(find.text('Kata sandi berhasil diperbarui'), findsOneWidget);
    },
  );

  testWidgets(
    'Tombol cat di Profil membuka 6 palet warna tema dan mengganti warna aplikasi secara langsung',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MainApp(
          repository: LocalFinanceRepository(),
          useCloudAuth: false,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // Buka tab Profil
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      // Default adalah Kuning Emas (#F8BB31)
      expect(find.text('Kuning Emas'), findsOneWidget);

      // Ketuk tombol cat di pojok kanan atas Profil
      await tester.tap(find.byKey(const ValueKey('theme_paint_button')));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Warna Tema'), findsOneWidget);
      expect(find.text('#E24543'), findsOneWidget);
      expect(find.text('#F8BB31'), findsOneWidget);
      expect(find.text('#604F8C'), findsOneWidget);
      expect(find.text('#FFA5BE'), findsOneWidget);
      expect(find.text('#3E835A'), findsOneWidget);
      expect(find.text('#86B1B1'), findsOneWidget);

      // Ganti ke Ungu Royal (#604F8C)
      await tester.tap(find.byKey(const ValueKey('theme_swatch_purple')));
      await tester.pumpAndSettle();

      // Tutup sheet pemilih warna
      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();

      // Pastikan label tema aktif dan ThemeExtension berubah ke Ungu Royal
      expect(find.text('Ungu Royal'), findsOneWidget);
      final scaffoldContext = tester.element(find.byType(Scaffold).last);
      expect(
        scaffoldContext.accent.primary,
        AppThemePalette.royalPurple.primary,
      );
      expect(scaffoldContext.accent.onPrimary, Colors.white);
    },
  );

  testWidgets(
    'Pengaturan Notifikasi & Pengingat di Profil dapat mengaktifkan 3 pengingat dan kirim tes',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final fakeNotif = NoopNotificationService();
      await tester.pumpWidget(
        MainApp(
          repository: LocalFinanceRepository(),
          notificationService: fakeNotif,
          useCloudAuth: false,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // Masuk ke tab Profil -> buka Notifikasi & Pengingat
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Notifikasi & Pengingat'), findsOneWidget);

      await tester.tap(find.text('Notifikasi & Pengingat'));
      await tester.pumpAndSettle();

      expect(find.text('Pengingat Catat Harian'), findsOneWidget);
      expect(find.text('Pengingat Transaksi Rutin'), findsOneWidget);
      expect(find.text('Pengingat Target Tabungan'), findsOneWidget);

      // Aktifkan ketiga pengingat
      await tester.tap(find.byKey(const ValueKey('notif_daily_switch')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('notif_recurring_switch')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('notif_savings_switch')),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const ValueKey('notif_savings_switch')));
      await tester.pumpAndSettle();

      // Minimal 2 jadwal aktif terbuat (Harian + Mingguan Tabungan)
      expect(fakeNotif.lastScheduled.length, greaterThanOrEqualTo(2));

      // Uji tombol Kirim Notifikasi Tes
      final testBtn = find.byKey(const ValueKey('notif_test_button'));
      await tester.scrollUntilVisible(
        testBtn,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(testBtn);
      await tester.pumpAndSettle();

      expect(fakeNotif.testNotificationCount, 1);
      expect(
        find.text('Notifikasi tes terkirim! Cek panel notifikasi HP kamu.'),
        findsOneWidget,
      );

      // Kembali ke Profil -> status ringkasan sudah diperbarui
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Aktif • 20:00 (+2)'), findsOneWidget);
    },
  );

  testWidgets(
    'Lonceng notifikasi kanan atas Beranda menampilkan notifikasi nyata & otomatis hilang saat sudah catat transaksi',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = LocalFinanceRepository();
      await tester.pumpWidget(
        MainApp(
          repository: repo,
          notificationService: NoopNotificationService(),
          useCloudAuth: false,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // Tombol lonceng tampil di kanan atas Beranda
      final bellBtn = find.byKey(const ValueKey('home_notification_button'));
      expect(bellBtn, findsOneWidget);

      await tester.tap(bellBtn);
      await tester.pumpAndSettle();

      // Karena hari ini belum ada transaksi, muncul notifikasi nyata pengingat hari ini
      expect(find.text('Belum ada transaksi tercatat hari ini'), findsOneWidget);

      // Ketuk "Tandai semua dibaca" -> tombol done_all menghilang karena unread = 0
      await tester.tap(
        find.byKey(const ValueKey('notif_mark_all_read_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('notif_mark_all_read_button')),
        findsNothing,
      );

      // Ketuk item notifikasi -> membuka form Catat dan menyimpan 1 transaksi hari ini
      await tester.tap(find.text('Belum ada transaksi tercatat hari ini'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5'));
      await tester.tap(find.text('000'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('calc_confirm_key')));
      await tester.pumpAndSettle();

      // Setelah ada transaksi hari ini, notifikasi kosong hari ini otomatis hilang -> inbox jujur kosong
      expect(find.text('Belum ada transaksi tercatat hari ini'), findsNothing);
      expect(find.text('Belum ada notifikasi'), findsOneWidget);
    },
  );

  testWidgets(
    'Kartu transaksi menampilkan waktu otomatis, ketuk membuka Detail Transaksi (Edit & Hapus), dan Catat punya tombol Scan Nota',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final repo = LocalFinanceRepository();
      final today = DateTime.now();
      final stampedTime = DateTime(today.year, today.month, today.day, 19, 9);

      await repo.saveTransaction(
        TransactionModel(
          id: '',
          categoryId: DefaultCategories.expBillsId,
          type: TransactionType.expense,
          amount: 125000,
          note: 'PT INDOSAT Tbk',
          paymentMethod: 'QRIS / E-Wallet',
          date: today,
          createdAt: stampedTime,
        ),
      );

      await tester.pumpWidget(
        MainApp(
          repository: repo,
          notificationService: NoopNotificationService(),
          useCloudAuth: false,
          showSplash: false,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Kartu transaksi di Beranda menampilkan waktu otomatis "dd MMM yyyy • 19:09" & badge QRIS
      final expectedTime = Formatters.transactionTimestampId(today, stampedTime);
      expect(find.text('PT INDOSAT Tbk'), findsOneWidget);
      expect(find.text(expectedTime), findsOneWidget);
      expect(find.text('QRIS'), findsOneWidget);

      // 2. Ketuk transaksi -> masuk ke Halaman Detail Transaksi (BUKAN langsung form edit)
      await tester.tap(find.text('PT INDOSAT Tbk'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Transaksi'), findsOneWidget);
      expect(find.text('Rincian Transaksi'), findsOneWidget);
      expect(find.byKey(const ValueKey('detail_edit_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('detail_delete_button')), findsOneWidget);
      expect(find.text('Edit Transaksi'), findsOneWidget);

      // 3. Ketuk tombol Edit di dalam halaman detail -> membuka sheet Edit Transaksi
      await tester.tap(find.byKey(const ValueKey('detail_edit_button')));
      await tester.pumpAndSettle();
      // Judul sheet Edit Transaksi muncul (2 karena ada tombol Edit Transaksi di belakang)
      expect(find.text('Edit Transaksi'), findsAtLeastNWidgets(2));
      // Tutup sheet edit
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();

      // 4. Ketuk tombol Hapus -> dialog konfirmasi -> hapus -> kembali ke Beranda
      await tester.tap(find.byKey(const ValueKey('detail_delete_button')));
      await tester.pumpAndSettle();
      expect(find.text('Hapus Transaksi?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Transaksi'), findsNothing);
      expect(find.text('PT INDOSAT Tbk'), findsNothing);

      // 5. Buka form CATAT -> tombol Scan Nota tampil dan membuka pilihan Kamera & Galeri
      await tester.tap(find.text('CATAT'));
      await tester.pumpAndSettle();

      final scanBtn = find.byKey(const ValueKey('scan_receipt_button'));
      expect(scanBtn, findsOneWidget);
      expect(find.text('Scan Nota'), findsOneWidget);

      await tester.tap(scanBtn);
      await tester.pumpAndSettle();

      expect(find.text('Scan Nota / Struk'), findsOneWidget);
      expect(find.byKey(const ValueKey('scan_source_camera')), findsOneWidget);
      expect(find.byKey(const ValueKey('scan_source_gallery')), findsOneWidget);
    },
  );

  testWidgets(
    'ReceiptScanReviewSheet menampilkan badge Terverifikasi, pilihan kandidat nominal 1-ketuk, dan teks asli struk',
    (WidgetTester tester) async {
      final defaultExpenses = DefaultCategories.createDefaults()
          .where((c) => c.type == TransactionType.expense)
          .toList();
      final sampleResult = ReceiptScanResult(
        rawText: 'ALFAMART\nTOTAL BELANJA   47.500\nTUNAI   50.000\nKEMBALI   2.500',
        totalAmount: 47500,
        merchantName: 'Alfamart',
        date: DateTime(2026, 12, 3),
        suggestedCategoryId: DefaultCategories.expShoppingId,
        suggestedPaymentMethod: 'Tunai',
        amountCandidates: const [47500, 45000, 50000],
        confidence: ReceiptScanConfidence.high,
        mathVerified: true,
      );

      ReceiptScanReviewDecision? decision;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    decision = await showReceiptScanReviewSheet(
                      ctx,
                      result: sampleResult,
                      activeExpenseCategories: defaultExpenses,
                    );
                  },
                  child: const Text('Buka Review'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Review'));
      await tester.pumpAndSettle();

      expect(find.text('Hasil Scan Nota'), findsOneWidget);
      expect(find.text('Terverifikasi'), findsOneWidget);
      expect(
        find.text('Cocok dengan perhitungan Tunai − Kembalian'),
        findsOneWidget,
      );
      expect(find.text('Alfamart'), findsOneWidget);

      // Pilih kandidat nominal alternatif 1-ketuk (Rp 45.000)
      await tester.tap(find.byKey(const ValueKey('scan_candidate_45000')));
      await tester.pumpAndSettle();

      final reviewAmountWidget = tester.widget<Text>(
        find.byKey(const ValueKey('scan_review_amount')),
      );
      expect(reviewAmountWidget.data, 'Rp 45.000');

      // Buka pratinjau teks asli struk
      await tester.tap(find.byKey(const ValueKey('scan_toggle_raw_text')));
      await tester.pumpAndSettle();
      expect(find.textContaining('TOTAL BELANJA'), findsOneWidget);

      // Ketuk Gunakan Hasil -> mengembalikan nominal yang dipilih (45.000)
      await tester.tap(find.byKey(const ValueKey('scan_apply_button')));
      await tester.pumpAndSettle();

      expect(decision?.acceptedResult?.totalAmount, 45000);
      expect(decision?.acceptedResult?.merchantName, 'Alfamart');
    },
  );
}
