# PayoCatet

Aplikasi pencatat keuangan pribadi (pemasukan & pengeluaran harian) berbasis **Flutter (Material 3)** dan **Supabase** (Auth, PostgreSQL, & Row Level Security).

## Fitur Utama
- **Autentikasi & Cloud Sync (Supabase):** Masuk dengan Google atau Email/Password dengan isolasi data per akun menggunakan Row Level Security (RLS).
- **Input Cepat (`< 10 detik`):** Modal *bottom sheet* satu tangan dengan toggle Pengeluaran/Pemasukan, auto-format ribuan (`25.000`), tombol nominal cepat, pilihan metode bayar, dan geser hapus dengan *Undo*.
- **Arus Kas & Budget Bulanan:** Ringkasan pemasukan, pengeluaran, selisih bulanan, pengeluaran hari ini, serta *progress bar* batas anggaran (hijau / kuning / merah).
- **Kategori Kustom & Soft Delete:** Tambah/edit nama, 35 ikon Material, dan 12 warna kategori tanpa merusak histori transaksi lama (`is_archived`).
- **Transaksi Berulang Otomatis (Recurring):** Jadwal Harian, Mingguan, Bulanan, dan Tahunan dengan fungsi RPC atomik anti-duplikat dan *anchor day* akhir bulan.
- **Statistik Grafik Donat:** Visualisasi proporsi kategori menggunakan `fl_chart`, rata-rata harian, dan rincian per kategori.
- **Mode Gelap & Terang:** Tema Material 3 lengkap.

## Setup Database Supabase
1. Buka **Supabase Dashboard → SQL Editor → New query**.
2. Jalankan seluruh skrip pada [`supabase/schema.sql`](supabase/schema.sql).
3. *(Opsional untuk Login Google)* Aktifkan provider **Google** di **Authentication → Providers → Google** dan tambahkan `io.payocatet.app://login-callback` pada **Authentication → URL Configuration → Redirect URLs**.

## Menjalankan & Build
```bash
flutter pub get
flutter run
flutter build apk --release
```
