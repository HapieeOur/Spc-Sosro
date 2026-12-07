# Design Spec: Revisi Fitur & Perbaikan SPC Sosro WMS

**Tanggal:** 2026-12-02
**Pendekatan:** Opsi A — Sederhanakan `Palet & Baris` menjadi `Master Palet` sambil mempertahankan menu `Blok & Rak`, serta menghubungkan keduanya ke form Barang Masuk User. Seluruh bug data, grafik bulanan, penghapusan foto produk, dan fitur unduh foto QR diselesaikan sekaligus.

## 1. Tujuan & Cakupan

### Tujuan Utama
1. **Live Search di Scan QR & Pemilih Lokasi Barang Masuk User**: Memudahkan operator mencari Blok, Rak, maupun Palet di dalam modal `QrScanModal` dan `_showLocationPicker`.
2. **Search & Filter Tanggal Riwayat Transaksi Admin**: Menyamakan kemampuan filter di `AllTransactionsScreen` Admin dengan milik User (pencarian teks, filter jenis transaksi, rentang tanggal cepat/kustom), menampilkan `transactionDate` dan detail produk dengan benar.
3. **Penggabungan Palet & Baris menjadi Master Palet**: Menghapus tab redundant *Master Baris* pada `PalletsScreen` (karena `PalletItem` sudah memuat atribut Blok dan Baris/Rak), serta menghubungkan daftar Palet ke Barang Masuk User.
4. **Unduh QR Code Menjadi Foto PNG (Admin)**: Memungkinkan Admin mengunduh kartu QR (lengkap dengan label, kode, dan latar putih siap cetak) ke Galeri (`Pictures/SPC_Sosro`) serta membagikan file gambar PNG dari `QrCodeDialog` maupun `QrGeneratorScreen`.

### Perbaikan Masalah Tambahan (Ditemukan Saat Audit)
5. **Parsing Relasi Detail Transaksi**: `StockTransaction.fromJson` membaca `json['details'] ?? json['stock_transaction_details']` agar hasil query PostgREST `select('*, stock_transaction_details(*)')` terbaca oleh search nama produk dan rincian sheet detail.
6. **Statistik Bulanan Real di Dashboard Admin**: Mengganti proyeksi angka dummy di `_AdminAnalyticsCard` dengan agregasi transaksi 6 bulan terakhir dari database (`StockRepository.getMonthlyTrends`).
7. **Hapus Foto Produk & Tampilan Thumbnail Dashboard**: Memperbaiki `ProductRepository.adminSaveProduct` agar menghapus entri `product_images` ketika foto dikosongkan (`null`), serta menampilkan `ProductThumbnail` pada kartu stok di `AdminDashboardScreen` dan `UserDashboardScreen`.

### Non-Goals / Batasan
- Tidak mengubah skema tabel inti PostgreSQL / RPC `create_stock_transaction` yang sudah ter-deploy di Supabase.
- Tidak menambahkan package eksternal baru yang membutuhkan akses jaringan saat Gradle/Flutter build offline jika kemampuan native Android/Flutter sudah mencukupi.

## 2. Arsitektur & Komponen yang Disentuh

- **Models & Helpers**:
  - `lib/models/stock_transaction.dart`: fallback key `stock_transaction_details`.
  - `lib/models/pallet_model.dart`: tambah `toWarehouseLocation()` pada `PalletItem` agar terintegrasi mulus dengan `TransactionFormState.selectedLocation` dan `QrScanModal`.
  - `lib/core/utils/transaction_filter.dart`: pure functions untuk filter transaksi (`filterTransactions`) dan filter lokasi scan (`filterLocations`) agar dipakai bersama oleh User & Admin tanpa duplikasi.
- **Repositories & Providers**:
  - `lib/repositories/product_repository.dart`: dukungan hapus foto produk (`removeImage: true` ketika `imageUrl == null`).
  - `lib/repositories/pallet_repository.dart` & `lib/providers/pallet_provider.dart`: hapus kode dead/redundant *Master Baris* (`warehouseRowsProvider`, `getRows`, dll.).
  - `lib/repositories/stock_repository.dart` & `lib/providers/dashboard_provider.dart`: tambah `MonthTrend`, `aggregateMonthlyTrends()`, dan `adminMonthlyTrendProvider`.
- **Services & Native Android**:
  - `android/app/src/main/kotlin/com/example/spc_sosro/MainActivity.kt` & `AndroidManifest.xml`: `MethodChannel('com.example.spc_sosro/media_saver')` untuk menyimpan byte PNG ke Galeri Android (`MediaStore.Images.Media` di API 29+ dan direktori `Pictures/SPC_Sosro` di API < 29).
  - `lib/services/qr_export_service.dart`: render `GlobalKey` `RepaintBoundary` menjadi PNG resolusi tinggi (`pixelRatio: 3.0`), simpan ke Galeri via `MethodChannel`, dan bagikan gambar PNG via `share_plus`.
- **Widgets & Screens**:
  - `lib/widgets/qr_code_widget.dart`: `PrintableQrCard`, tombol Unduh Foto & Bagikan Gambar di `QrCodeDialog`, serta kolom Search real-time di `QrScanModal`.
  - `lib/screens/admin/qr_generator_screen.dart`: pembungkus `RepaintBoundary` `PrintableQrCard` + tombol **Unduh Foto** & **Bagikan Foto**.
  - `lib/screens/admin/pallets_screen.dart` & `admin_dashboard_screen.dart`: ubah menjadi **Master Palet** tunggal dengan filter status, hubungkan ke dashboard, serta tampilkan `ProductThumbnail` & statistik bulanan real di `AdminDashboardScreen`.
  - `lib/screens/admin/all_transactions_screen.dart`: `ConsumerStatefulWidget` dengan Search bar, filter tipe, filter status, filter tanggal (`Semua`, `Hari Ini`, `7 Hari`, `Pilih Tanggal`), tanggal `transactionDate`, dan ringkasan item produk.
  - `lib/screens/user/transaction_form_screen.dart`: gabungkan daftar lokasi `Blok & Rak` + `Master Palet` di `QrScanModal` dan `_showLocationPicker` (dilengkapi search bar).
  - `lib/screens/user/user_dashboard_screen.dart`: tampilkan `ProductThumbnail` di kartu stok produk.
