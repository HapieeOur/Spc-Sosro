# Revisi & Perbaikan SPC Sosro WMS Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Menyelesaikan 4 revisi fitur (search di QR scan barang masuk, search & filter tanggal riwayat admin, penyatuan Master Palet, unduh QR sebagai foto PNG) beserta 3 perbaikan bug nyata (`stock_transaction_details`, statistik bulanan real, hapus & thumbnail foto produk).

**Architecture:** Logika pemfilteran, agregasi tren bulanan, dan konversi Palet diekstrak ke pure Dart functions agar dapat diuji ketat via TDD. Penyimpanan gambar QR PNG memanfaatkan `RepaintBoundary` native Flutter dan Android `MediaStore` via `MethodChannel` tanpa tambahan dependensi pihak ketiga.

**Tech Stack:** Flutter 3.47.7 (Dart ^3.8.0), Riverpod 2.6.1, Supabase Flutter, `mobile_scanner` ^7.5.0, `qr` ^3.0.2, `share_plus` ^10.1.4, `shared_preferences` ^2.5.3, Kotlin (`MethodChannel` MediaStore).

**Spec:** `docs/superpowers/specs/2026-12-02-revisi-sosro-wms-design.md`

## Global Constraints

- Bahasa antarmuka pengguna: Bahasa Indonesia (konsisten dengan tema Merah Sosro `AppColors.merahSosro`).
- Tidak menambah package baru ke `pubspec.yaml` yang memicu masalah build offline; gunakan library bawaan SDK & plugin yang sudah terpasang.
- Tidak mengubah signature RPC PostgreSQL (`create_stock_transaction`, `admin_save_product`, dll.).
- Semua fungsi/perubahan logika wajib melalui siklus TDD (Red -> Green -> Refactor) dan verifikasi akhir (`flutter analyze` = 0 issues, `flutter test` = 100% pass).

## Review Focus

- **Parsing Relasi Kosong/Alternatif**: PostgREST mengembalikan child table di key `stock_transaction_details`, sedangkan RPC/cache bisa memakai `details` — kedua bentuk (dan list kosong/null) wajib diparsing tanpa melempar error tipe.
- **Query Pencarian Kosong / Karakter Spesial / Case-Insensitive**: Search di QR scan dan riwayat transaksi tidak boleh sensitif huruf besar/kecil dan aman saat `note`/`description` bernilai `null`.
- **Duplikasi ID Lokasi vs Palet saat Digabung**: Gabungan `WarehouseLocation` (`Blok & Rak`) dan `PalletItem` tidak boleh menghasilkan duplikasi kode QR atau kegagalan pencocokan saat scanning QR `PALLET:...`, `LOC:...`, maupun kode polos `PLT-A01`.
- **Rentang Tanggal Lintas Bulan/Tahun pada Grafik Bulanan**: Perhitungan 6 bulan terakhir saat bulan Januari–Mei (mundur ke tahun sebelumnya) serta status transaksi `voided` tidak boleh ikut dihitung ke volume masuk/keluar bulanan.
- **Null-safe Penghapusan Foto Produk**: Menghapus foto produk yang sebelumnya ada (`imageUrl == null` saat edit) harus membersihkan entri `product_images` baik untuk key `productId` maupun `code`, bukan mengabaikannya.

---

### Task 1: Fix `StockTransaction.fromJson` + Extract Pure Filter & Aggregation Helpers

**Files:**
- Create: `lib/core/utils/transaction_filter.dart`
- Modify: `lib/models/stock_transaction.dart:70-75`
- Test: `test/transaction_and_location_test.dart`

**Interfaces:**
- Produces:
  - `List<StockTransaction> filterTransactions(List<StockTransaction> transactions, {String searchQuery = '', TransactionStatus? status})`
  - `List<WarehouseLocation> filterLocations(List<WarehouseLocation> locations, String searchQuery)`

- [ ] **Step 1: Write the failing test**

Create `test/transaction_and_location_test.dart` testing:
1. `StockTransaction.fromJson` parsing `stock_transaction_details` (PostgREST key) and `details` (fallback key).
2. `filterTransactions` matching product name snapshot, product code snapshot, transactionNo, operatorNameSnapshot, note, and optional `TransactionStatus`.
3. `filterLocations` matching block, rack, code, description case-insensitively and ignoring empty query.

- [ ] **Step 2: Run test to verify it fails**
Run: `/home/hapiee/development/flutter/bin/flutter test test/transaction_and_location_test.dart`
Expected: FAIL (`transaction_filter.dart` not found & `details` empty for `stock_transaction_details`).

- [ ] **Step 3: Implement minimal code**
1. Update `lib/models/stock_transaction.dart` line 70 to check `(json['details'] ?? json['stock_transaction_details']) as List<dynamic>?`.
2. Implement `filterTransactions` and `filterLocations` in `lib/core/utils/transaction_filter.dart`.

- [ ] **Step 4: Run test to verify it passes**
Run: `/home/hapiee/development/flutter/bin/flutter test test/transaction_and_location_test.dart`
Expected: PASS.

---

### Task 2: Fix Product Photo Removal & Expose Thumbnail on Admin & User Dashboards

**Files:**
- Modify: `lib/repositories/product_repository.dart`
- Modify: `lib/screens/admin/products_screen.dart:245-356, 697-705`
- Modify: `lib/screens/admin/admin_dashboard_screen.dart:548-630, 825-926`
- Modify: `lib/screens/user/user_dashboard_screen.dart:27-35, 300-350, 458-555`
- Test: `test/product_image_test.dart`

**Interfaces:**
- Consumes: `ProductThumbnail` (`lib/widgets/product_thumbnail.dart`)
- Produces: Pure helper `Map<String, String> resolveProductImages(List<Product> products)` or in-repo static method `ProductRepository.applyImageMutation(Map<String, String> currentMap, {String? productId, required String code, String? imageUrl})` so image add/update/delete map behavior is unit-tested cleanly!

- [ ] **Step 1: Write the failing test**
Test `ProductRepository.applyImageMutation` verifying:
- Setting non-empty `imageUrl` writes both `code` and `productId`.
- Passing `null` or empty `imageUrl` deletes both `productId` and `code` keys cleanly.
- Handling empty string `image_url` fallback when merging `imageMap`.

- [ ] **Step 2: Run test to verify it fails**
Run: `/home/hapiee/development/flutter/bin/flutter test test/product_image_test.dart`
Expected: FAIL (`applyImageMutation` undefined).

- [ ] **Step 3: Implement minimal fix & Dashboard Thumbnails**
1. Add `applyImageMutation` static helper & call it inside `adminSaveProduct` (removing image keys when `imageUrl == null || imageUrl.trim().isEmpty`). Fix empty-string check on `p.imageUrl`.
2. Pass `productName: product.name` in `ProductsScreen` `_buildProductThumbnail`.
3. Show `ProductThumbnail` in `AdminDashboardScreen._buildModernStockCard` (using `allProductsProvider`) and `UserDashboardScreen._buildProductStockCard` (using `activeProductsProvider`).

- [ ] **Step 4: Run test to verify it passes**
Run: `/home/hapiee/development/flutter/bin/flutter test test/product_image_test.dart`
Expected: PASS.

---

### Task 3: Merge Palet & Baris into Unified Master Palet & Connect to Barang Masuk User

**Files:**
- Modify: `lib/models/pallet_model.dart` (remove unused `WarehouseRowItem`, add `toWarehouseLocation()`, add `mergeLocationsAndPallets` helper or test `toWarehouseLocation`)
- Modify: `lib/repositories/pallet_repository.dart` (remove row CRUD methods)
- Modify: `lib/providers/pallet_provider.dart` (remove `warehouseRowsProvider`, expose `combinedWarehouseLocationsProvider`)
- Modify: `lib/screens/admin/pallets_screen.dart` (remove TabBar & Master Baris tab; unified Master Palet screen with status filter chips `Semua / Tersedia / Terisi / Maintenance` and single `+ Tambah Palet` FAB)
- Modify: `lib/screens/admin/admin_dashboard_screen.dart:450-465` (update quick tile label to `Master Palet` / `Stok & Rak`)
- Modify: `lib/screens/user/transaction_form_screen.dart` (consume `combinedWarehouseLocationsProvider` or merge `warehouseLocationsProvider` + `warehousePalletsProvider` so Palets appear in Barang Masuk picker & QR scan!)
- Test: `test/pallet_merge_test.dart`

**Interfaces:**
- Produces: `WarehouseLocation PalletItem.toWarehouseLocation()`, `List<WarehouseLocation> mergeWarehouseLocations(List<WarehouseLocation> locations, List<PalletItem> pallets)`

- [ ] **Step 1: Write the failing test**
Test in `test/pallet_merge_test.dart`:
- `PalletItem.toWarehouseLocation()` sets `id: 'pallet-${item.code}'`, `block`, `rack: row`, `code`, and matches QR format.
- `mergeWarehouseLocations` combines Blok & Rak with Master Palet without duplicating identical codes.

- [ ] **Step 2: Run test to verify it fails**
Run: `/home/hapiee/development/flutter/bin/flutter test test/pallet_merge_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement unified Master Palet & integration**
1. Add `toWarehouseLocation()` & `mergeWarehouseLocations(...)` and remove unused `WarehouseRowItem` / `warehouseRowsProvider` / row repository methods.
2. Simplify `PalletsScreen` to unified Master Palet screen (no Baris tab, clean status chips, instant search, Cetak QR button, `+ Tambah Palet` FAB).
3. Update `AdminDashboardScreen` Quick Action tile label and connect `warehousePalletsProvider` + `warehouseLocationsProvider` in `TransactionFormScreen`.

- [ ] **Step 4: Run test to verify it passes**
Run: `/home/hapiee/development/flutter/bin/flutter test test/pallet_merge_test.dart`
Expected: PASS.

---

### Task 4: Live Search in Scan QR & Location Picker Modal (User Barang Masuk)

**Files:**
- Modify: `lib/widgets/qr_code_widget.dart:208-614` (`QrScanModal`)
- Modify: `lib/screens/user/transaction_form_screen.dart:33-116` (`_showLocationPicker` + `_showProductPicker` search enhancement)
- Test: Covered by `test/transaction_and_location_test.dart` + widget test in `test/qr_widget_test.dart`

**Interfaces:**
- Consumes: `filterLocations(List<WarehouseLocation> locations, String searchQuery)` from Task 1.

- [ ] **Step 1: Write the failing widget test**
In `test/qr_widget_test.dart`:
- Pump a test harness wrapping `QrScanModal` (or its searchable picker widget `QrLocationSearchList`) with 3 locations (`Blok A - Rak 01`, `Blok B - Rak 02`, `PLT-C01`).
- Enter `'PLT'` in the Search `TextField` (`Key('qr_search_field')`) and verify only `PLT-C01` chip/item remains visible!

- [ ] **Step 2: Run test to verify it fails**
Run: `/home/hapiee/development/flutter/bin/flutter test test/qr_widget_test.dart`
Expected: FAIL (`qr_search_field` / search filtering not found).

- [ ] **Step 3: Implement Search in `QrScanModal` & `_showLocationPicker`**
1. Extract/use `filterLocations` inside `_QrScanModalState` driven by `_searchController` (`Key('qr_search_field')`). Make `MobileScanner` safely optional or handled if controller error occurs in test/headless environment. Show clear empty-search message when nothing matches.
2. Add live search bar in `_showLocationPicker` (using `StatefulBuilder`) in `TransactionFormScreen`.

- [ ] **Step 4: Run test to verify it passes**
Run: `/home/hapiee/development/flutter/bin/flutter test test/qr_widget_test.dart`
Expected: PASS.

---

### Task 5: QR Code Download as High-Res PNG Image & Image Share (Admin)

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml` (add `WRITE_EXTERNAL_STORAGE` `maxSdkVersion="28"`)
- Modify: `android/app/src/main/kotlin/com/example/spc_sosro/MainActivity.kt` (implement `MethodChannel("com.example.spc_sosro/media_saver")` saving PNG bytes to Android Pictures/SPC_Sosro via MediaStore on API 29+ and public Pictures + MediaScanner on API < 29)
- Create: `lib/services/qr_export_service.dart` (PNG capture via `RepaintBoundary`, sanitize filename, save via MethodChannel with graceful temp/doc fallback, share PNG via `Share.shareXFiles`)
- Modify: `lib/widgets/qr_code_widget.dart` (`PrintableQrCard` + Download Photo & Share Photo buttons in `QrCodeDialog`)
- Modify: `lib/screens/admin/qr_generator_screen.dart` (wrap `PrintableQrCard` in `RepaintBoundary` + Download Photo button + Share PNG button)
- Test: `test/qr_widget_test.dart` (sanitized filename helper test + widget test verifying `PrintableQrCard` renders & `QrCodeDialog` shows Unduh Foto & Bagikan buttons)

**Interfaces:**
- Produces:
  - `class QrExportService`: `static String buildFileName(String label)`, `static Future<Uint8List?> captureWidgetPng(GlobalKey key)`, `static Future<String> saveQrImage(GlobalKey key, String label)`, `static Future<void> shareQrImage(GlobalKey key, String label, String rawData)`
  - `class PrintableQrCard extends StatelessWidget`

- [ ] **Step 1: Write the failing test**
Add tests in `test/qr_widget_test.dart`:
- `QrExportService.buildFileName('Blok A / Rak 01')` returns sanitized `.png` filename `QR_Blok_A_Rak_01.png`.
- Pumping `QrCodeDialog` displays `'Unduh Foto'` button and `'Bagikan'` button alongside `PrintableQrCard`.

- [ ] **Step 2: Run test to verify it fails**
Run: `/home/hapiee/development/flutter/bin/flutter test test/qr_widget_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement native MediaStore saver, `QrExportService`, `PrintableQrCard`, `QrCodeDialog`, and `QrGeneratorScreen`**
1. Update `AndroidManifest.xml` & `MainActivity.kt`.
2. Create `lib/services/qr_export_service.dart`.
3. Add `PrintableQrCard` & update `QrCodeDialog` + `QrGeneratorScreen`.

- [ ] **Step 4: Run test to verify it passes**
Run: `/home/hapiee/development/flutter/bin/flutter test test/qr_widget_test.dart`
Expected: PASS.

---

### Task 6: Search & Date Filter in Admin Transaction History + Real 6-Month Analytics Chart

**Files:**
- Modify: `lib/repositories/stock_repository.dart` (add `MonthTrend` or in `dashboard_data.dart`, `aggregateMonthlyTrends()`, `getMonthlyTrends()`)
- Modify: `lib/models/dashboard_data.dart` (add `MonthTrend` class)
- Modify: `lib/providers/dashboard_provider.dart` (add `adminMonthlyTrendProvider`)
- Modify: `lib/screens/admin/admin_dashboard_screen.dart` (wire `adminMonthlyTrendProvider` into `_AdminAnalyticsCard`, remove synthetic projection formula!)
- Modify: `lib/screens/admin/all_transactions_screen.dart` (convert to `ConsumerStatefulWidget`, search bar, type chips, status filter chips, date range chips + `showDateRangePicker`, `transactionDate` display, product list preview, uses shared `filterTransactions`)
- Modify: `lib/screens/user/transaction_history_screen.dart` (reuse shared `filterTransactions` from `lib/core/utils/transaction_filter.dart` to eliminate duplicate filter logic!)
- Test: `test/monthly_trend_test.dart`, `test/transaction_and_location_test.dart`

**Interfaces:**
- Produces:
  - `class MonthTrend { final int year; final int month; final int inBoxes; final int outBoxes; }`
  - `List<MonthTrend> aggregateMonthlyTrends(List<StockTransaction> transactions, {required DateTime now, int monthCount = 6})`
  - `FutureProvider.autoDispose<List<MonthTrend>> adminMonthlyTrendProvider`

- [ ] **Step 1: Write the failing test**
In `test/monthly_trend_test.dart`:
- Given transactions spanning across year boundary (e.g., `now = DateTime(2026, 2, 15)` -> 6 months `Sep 2025 .. Feb 2026`), including `stockIn`, `stockOut`, and `voided` transactions:
  - `aggregateMonthlyTrends` returns 6 ordered `MonthTrend` entries, excludes `voided` transactions, sums `inBoxes` and `outBoxes` accurately per `(year, month)`, and returns `0` (NOT fake projections!) for empty months!

- [ ] **Step 2: Run test to verify it fails**
Run: `/home/hapiee/development/flutter/bin/flutter test test/monthly_trend_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement `MonthTrend`, `getMonthlyTrends`, `_AdminAnalyticsCard`, and `AllTransactionsScreen` filters**
1. Add `MonthTrend` to `dashboard_data.dart`, `aggregateMonthlyTrends` & `getMonthlyTrends` to `StockRepository`, and `adminMonthlyTrendProvider` to `dashboard_provider.dart`.
2. Update `_AdminAnalyticsCard` in `admin_dashboard_screen.dart` to accept/watch `adminMonthlyTrendProvider` real monthly totals (0 when no transactions).
3. Upgrade `AllTransactionsScreen` with search bar, type & status chips, date range chips & picker, `transactionDate` display, and product breakdown summary; update `TransactionHistoryScreen` to reuse shared `filterTransactions`.

- [ ] **Step 4: Run test to verify it passes**
Run: `/home/hapiee/development/flutter/bin/flutter test test/monthly_trend_test.dart test/transaction_and_location_test.dart`
Expected: PASS.

---

### Task 7: Verification Before Completion & Build APK

- [ ] **Step 1**: Run full test suite: `/home/hapiee/development/flutter/bin/flutter test` (verify 0 failures across ALL tests).
- [ ] **Step 2**: Run static analyzer: `/home/hapiee/development/flutter/bin/flutter analyze` (verify "No issues found!").
- [ ] **Step 3**: Update `task.md` checklist & build release APK (`flutter build apk --release --android-skip-build-dependency-validation`) and copy to `spc_sosro_release.apk` so user can download immediately if desired, OR verify APK exit code 0!
