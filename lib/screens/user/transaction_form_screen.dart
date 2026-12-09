import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/date_formatter.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/core/utils/transaction_filter.dart';
import 'package:spc_sosro/models/product.dart';
import 'package:spc_sosro/models/stock_summary.dart';
import 'package:spc_sosro/models/warehouse_location.dart';
import 'package:spc_sosro/providers/auth_provider.dart';
import 'package:spc_sosro/providers/dashboard_provider.dart';
import 'package:spc_sosro/providers/pallet_provider.dart';
import 'package:spc_sosro/providers/products_provider.dart';
import 'package:spc_sosro/providers/transaction_form_provider.dart';
import 'package:spc_sosro/widgets/app_button.dart';
import 'package:spc_sosro/widgets/product_thumbnail.dart';
import 'package:spc_sosro/widgets/qr_code_widget.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  final TransactionType type;

  const TransactionFormScreen({
    super.key,
    required this.type,
  });

  @override
  ConsumerState<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  void _showLocationPicker(List<WarehouseLocation> locations) {
    final searchController = TextEditingController();
    String searchQuery = '';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final filtered = filterLocations(locations, searchQuery);

            return Container(
              height: MediaQuery.of(context).size.height * 0.72,
              decoration: const BoxDecoration(
                color: AppColors.permukaan,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.garis,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pilih Lokasi Blok & Rak',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.tinta,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: 'Cari kode, blok, atau rak...',
                        hintStyle: const TextStyle(fontSize: 13, color: AppColors.abuTinta),
                        prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.abuTinta),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18, color: AppColors.abuTinta),
                                onPressed: () {
                                  searchController.clear();
                                  setSheetState(() => searchQuery = '');
                                },
                              )
                            : null,
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.kertas,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.garis),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.garis),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onChanged: (val) => setSheetState(() => searchQuery = val),
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.garis),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('Tidak ada data lokasi Blok & Rak yang cocok'))
                        : ListView.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (_, unused) => const Divider(height: 1, color: AppColors.garis),
                            itemBuilder: (context, idx) {
                              final loc = filtered[idx];
                              final isPallet = loc.id.startsWith('pallet-');
                              return ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.merahMuda,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    isPallet ? Icons.pallet : Icons.grid_view_rounded,
                                    color: AppColors.merahSosro,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  isPallet ? '${loc.code} • ${loc.displayName}' : loc.displayName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColors.tinta,
                                  ),
                                ),
                                subtitle: Text(
                                  'Kode: ${loc.code}${loc.description != null ? " • ${loc.description}" : ""}',
                                  style: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
                                ),
                                onTap: () {
                                  ref.read(transactionFormFamily(widget.type).notifier).setSelectedLocation(loc);
                                  Navigator.pop(ctx);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showProductPicker(int lineIndex, List<Product> products) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
          decoration: const BoxDecoration(
            color: AppColors.permukaan,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.garis,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pilih Produk Sosro',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.tinta,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.garis),
              Expanded(
                child: products.isEmpty
                    ? const Center(child: Text('Tidak ada produk tersedia'))
                    : ListView.separated(
                        itemCount: products.length,
                        separatorBuilder: (_, index) => const Divider(height: 1, color: AppColors.garis),
                        itemBuilder: (context, idx) {
                          final product = products[idx];
                          return ListTile(
                            leading: ProductThumbnail(
                              imageUrl: product.imageUrl,
                              productName: product.name,
                              width: 44,
                              height: 44,
                              borderRadius: 8,
                            ),
                            title: Text(
                              product.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: AppColors.tinta,
                              ),
                            ),
                            subtitle: Text(
                              'Konfigurasi: ${product.rowsPerPallet} susun × ${product.boxesPerRow} dus = ${product.boxesPerPallet} dus/palet',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.abuTinta,
                              ),
                            ),
                            onTap: () {
                              ref
                                  .read(transactionFormFamily(widget.type).notifier)
                                  .updateProduct(lineIndex, product);
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPreviewSheet(BuildContext context, TransactionFormState formState) {
    final profile = ref.read(currentProfileProvider);
    final isIn = widget.type == TransactionType.stockIn;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: AppColors.permukaan,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.garis,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isIn ? AppColors.daunMuda : AppColors.merahMuda,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        isIn ? Icons.move_to_inbox_rounded : Icons.outbox_rounded,
                        color: isIn ? AppColors.daunTua : AppColors.merahSosro,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isIn ? 'Konfirmasi Barang Masuk' : 'Konfirmasi Barang Keluar',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.tinta,
                            ),
                          ),
                          const Text(
                            'Periksa lembar tally sebelum disimpan ke database',
                            style: TextStyle(fontSize: 12, color: AppColors.abuTinta),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.garis),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Ringkasan Header Slip
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.kertas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.garis),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  isIn ? 'Tanggal Barang Masuk:' : 'Tanggal Transaksi:',
                                  style: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
                                ),
                                Text(
                                  DateFormatter.formatDate(formState.transactionDate ?? DateTime.now()),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.tinta),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Petugas / Operator:',
                                    style: TextStyle(fontSize: 12, color: AppColors.abuTinta)),
                                Text(
                                  profile?.fullName ?? '-',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.tinta),
                                ),
                              ],
                            ),
                            if (formState.selectedLocation != null) ...[
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    isIn ? 'Lokasi Penyimpanan:' : 'Lokasi Pengambilan:',
                                    style: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      '${formState.selectedLocation!.displayName} (${formState.selectedLocation!.code})',
                                      textAlign: TextAlign.end,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.merahSosro),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Rincian Produk Tally:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.tinta,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // List Item
                      for (int i = 0; i < formState.lines.length; i++)
                        if (formState.lines[i].product != null) ...[
                          _buildPreviewLineCard(i + 1, formState.lines[i]),
                          const SizedBox(height: 8),
                        ],
                      const SizedBox(height: 16),
                      // Total Akhir
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isIn ? AppColors.daunMuda : AppColors.kuningMarkaMuda,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isIn
                                ? AppColors.daun.withValues(alpha: 0.3)
                                : AppColors.kuningMarka.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'TOTAL ${isIn ? "MASUK" : "KELUAR"}:',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: isIn ? AppColors.daunTua : AppColors.teksPeringatan,
                              ),
                            ),
                            Text(
                              '${NumberFormatter.formatNumber(formState.grandTotalBoxes)} Dus',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: isIn ? AppColors.daunTua : AppColors.teksPeringatan,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(color: AppColors.garis),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Periksa Lagi',
                              style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.tinta)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isIn ? AppColors.daun : AppColors.merahSosro,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () async {
                            Navigator.pop(ctx);
                            _executeSubmit();
                          },
                          child: const Text(
                            'Simpan ke Gudang',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPreviewLineCard(int index, TransactionFormLine line) {
    final p = line.product;
    if (p == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 11,
                backgroundColor: AppColors.garis,
                child: Text(
                  '$index',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.tinta),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  p.name,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.tinta),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${NumberFormatter.formatNumber(line.totalBoxes)} Dus',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.tinta),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Palet: ${line.fullPallets} full | Susun: ${line.looseRows} baris | Dus: ${line.looseBoxes} dus',
            style: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
          ),
        ],
      ),
    );
  }

  Future<void> _executeSubmit() async {
    final notifier = ref.read(transactionFormFamily(widget.type).notifier);
    final success = await notifier.submit();

    if (!mounted) return;

    final formState = ref.read(transactionFormFamily(widget.type));

    if (success) {
      final trxNo = formState.successResult?['transaction_no'] ?? 'Berhasil';
      _showSuccessDialog(trxNo.toString());
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(formState.errorMessage ?? 'Gagal menyimpan transaksi'),
          backgroundColor: AppColors.bata,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _showSuccessDialog(String trxNo) {
    final isIn = widget.type == TransactionType.stockIn;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.permukaan,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          icon: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isIn ? AppColors.daunMuda : AppColors.merahMuda,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_circle_rounded,
              size: 48,
              color: isIn ? AppColors.daunTua : AppColors.merahSosro,
            ),
          ),
          title: const Text(
            'Transaksi Berhasil Dicatat!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.tinta,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Nomor Bukti Transaksi: $trxNo',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.merahSosro,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Perhitungan stok telah diperbarui secara otomatis di seluruh sistem pergudangan Sosro.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.abuTinta, height: 1.4),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.merahSosro,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  ref.read(transactionFormFamily(widget.type).notifier).reset();
                  ref.invalidate(dashboardProvider);
                  ref.invalidate(stockSummaryProvider);
                  ref.invalidate(adminMonthlyTrendProvider);
                  context.go('/user/dashboard');
                },
                child: const Text('Kembali ke Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final formState = ref.watch(transactionFormFamily(widget.type));
    final productsAsync = ref.watch(activeProductsProvider);
    final stockSummariesAsync = ref.watch(stockSummaryProvider);
    final locationsAsync = ref.watch(combinedWarehouseLocationsProvider);
    final isIn = widget.type == TransactionType.stockIn;

    final stockMap = <String, StockSummary>{};
    stockSummariesAsync.whenData((list) {
      for (final s in list) {
        stockMap[s.productId] = s;
      }
    });

    return Scaffold(
      backgroundColor: AppColors.kertas,
      appBar: AppBar(
        title: Text(
          isIn ? 'Catat Barang Masuk' : 'Catat Barang Keluar',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.tinta),
        ),
        backgroundColor: AppColors.permukaan,
        foregroundColor: AppColors.tinta,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.merahSosro)),
        error: (err, _) => Center(child: Text('Gagal memuat produk: $err')),
        data: (products) {
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Tipe Transaksi Banner
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isIn ? AppColors.daunMuda : AppColors.merahMuda,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isIn
                                ? AppColors.daun.withValues(alpha: 0.3)
                                : AppColors.merahSosro.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isIn ? Icons.move_to_inbox_rounded : Icons.outbox_rounded,
                              color: isIn ? AppColors.daunTua : AppColors.merahSosro,
                              size: 26,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isIn ? 'Barang Masuk (Inbound)' : 'Barang Keluar (Outbound)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isIn ? AppColors.daunTua : AppColors.merahSosro,
                                    ),
                                  ),
                                  Text(
                                    isIn
                                        ? 'Penerimaan stok dari produksi / pengembalian cabang'
                                        : 'Pengiriman pesanan distributor / mutasi antar gudang',
                                    style: const TextStyle(fontSize: 11, color: AppColors.tinta),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (isIn) ...[
                        // Tanggal Barang Masuk (Input Sendiri)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.garis),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.merahSosro),
                                      SizedBox(width: 8),
                                      Text(
                                        'Tanggal Barang Masuk',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.tinta,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.merahMuda,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'Input Sendiri',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.merahSosro,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              InkWell(
                                onTap: () async {
                                  final current = formState.transactionDate ?? DateTime.now();
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: current,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2035),
                                    builder: (context, child) {
                                      return Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: const ColorScheme.light(
                                            primary: AppColors.merahSosro,
                                            onPrimary: Colors.white,
                                            onSurface: AppColors.tinta,
                                          ),
                                        ),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (picked != null) {
                                    ref
                                        .read(transactionFormFamily(widget.type).notifier)
                                        .setTransactionDate(picked);
                                  }
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: AppColors.kertas,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.garis),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.event, size: 20, color: AppColors.merahSosro),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          DateFormatter.formatDate(formState.transactionDate ?? DateTime.now()),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.tinta,
                                          ),
                                        ),
                                      ),
                                      const Text(
                                        'Ubah',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.merahSosro,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(Icons.edit_calendar_rounded, size: 16, color: AppColors.merahSosro),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Lokasi Blok & Rak + QR Scanner (untuk Barang Masuk & Barang Keluar)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.garis),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      const Icon(Icons.warehouse_rounded, size: 18, color: AppColors.merahSosro),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          isIn
                                              ? 'Lokasi Simpan (Blok & Rak)'
                                              : 'Lokasi Keluar (Blok & Rak)',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.tinta,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Button Pindai QR
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.merahSosro,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  icon: const Icon(Icons.qr_code_scanner, size: 16),
                                  label: const Text('Scan QR', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                  onPressed: () {
                                    final locations = locationsAsync.maybeWhen(
                                      data: (list) => list,
                                      orElse: () => <WarehouseLocation>[],
                                    );
                                    QrScanModal.show(
                                      context,
                                      locations: locations,
                                      onLocationSelected: (loc) {
                                        ref
                                            .read(transactionFormFamily(widget.type).notifier)
                                            .setSelectedLocation(loc);
                                      },
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            InkWell(
                              onTap: () {
                                final locations = locationsAsync.maybeWhen(
                                  data: (list) => list,
                                  orElse: () => <WarehouseLocation>[],
                                );
                                _showLocationPicker(locations);
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: formState.selectedLocation != null ? AppColors.merahMuda : AppColors.kertas,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: formState.selectedLocation != null ? AppColors.merahSosro.withValues(alpha: 0.5) : AppColors.garis,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.grid_view_rounded,
                                      size: 20,
                                      color: formState.selectedLocation != null ? AppColors.merahSosro : AppColors.abuTinta,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: formState.selectedLocation != null
                                          ? Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  formState.selectedLocation!.displayName,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.tinta,
                                                  ),
                                                ),
                                                Text(
                                                  'Kode: ${formState.selectedLocation!.code}',
                                                  style: const TextStyle(fontSize: 11, color: AppColors.abuTinta),
                                                ),
                                              ],
                                            )
                                          : Text(
                                              isIn
                                                  ? 'Ketuk untuk memilih Blok & Rak tujuan...'
                                                  : 'Ketuk untuk memilih Blok & Rak asal keluar...',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.abuTinta,
                                              ),
                                            ),
                                    ),
                                    if (formState.selectedLocation != null)
                                      IconButton(
                                        icon: const Icon(Icons.close, size: 18, color: AppColors.bata),
                                        onPressed: () {
                                          ref.read(transactionFormFamily(widget.type).notifier).setSelectedLocation(null);
                                        },
                                      )
                                    else
                                      const Icon(Icons.arrow_drop_down, color: AppColors.abuTinta),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section Title & Counter
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Lembar Hitung Produk',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.tinta,
                            ),
                          ),
                          Text(
                            '${formState.lines.length} dari ${AppConstants.maxProductsPerTransaction} produk',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.abuTinta,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Dynamic Product Lines
                      for (int i = 0; i < formState.lines.length; i++) ...[
                        _buildLineItemCard(
                          index: i,
                          line: formState.lines[i],
                          products: products,
                          canRemove: formState.canRemoveLine,
                          stockSummary: formState.lines[i].product != null
                              ? stockMap[formState.lines[i].product!.id]
                              : null,
                          isOutbound: !isIn,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Tombol Tambah Produk
                      if (formState.canAddLine)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.merahSosro,
                            side: const BorderSide(color: AppColors.merahSosro, style: BorderStyle.solid),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                          label: const Text(
                            'Tambah Produk Lain (Maks. 5)',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            ref.read(transactionFormFamily(widget.type).notifier).addLine();
                          },
                        ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // Bottom Sticky Bar (Grand Total & Submit)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: const Border(top: BorderSide(color: AppColors.garis)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Grand Total Dus:',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.abuTinta,
                                ),
                              ),
                              Text(
                                'Semua produk terhitung',
                                style: TextStyle(fontSize: 10, color: AppColors.abuTinta),
                              ),
                            ],
                          ),
                          Text(
                            '${NumberFormatter.formatNumber(formState.grandTotalBoxes)} Dus',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: isIn ? AppColors.daunTua : AppColors.merahSosro,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        text: formState.isLoading
                            ? 'Menyimpan...'
                            : (isIn ? 'Pratinjau & Simpan Barang Masuk' : 'Pratinjau & Simpan Barang Keluar'),
                        isLoading: formState.isLoading,
                        variant: isIn ? AppButtonVariant.primary : AppButtonVariant.secondary,
                        onPressed: formState.isLoading || formState.grandTotalBoxes <= 0
                            ? null
                            : () => _showPreviewSheet(context, formState),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLineItemCard({
    required int index,
    required TransactionFormLine line,
    required List<Product> products,
    required bool canRemove,
    required StockSummary? stockSummary,
    required bool isOutbound,
  }) {
    final notifier = ref.read(transactionFormFamily(widget.type).notifier);
    final p = line.product;
    final isOverStock = isOutbound &&
        p != null &&
        stockSummary != null &&
        line.totalBoxes > stockSummary.stockBoxes;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isOverStock ? AppColors.bata : AppColors.garis,
          width: isOverStock ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.kertas,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Item #${index + 1}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.tinta,
                  ),
                ),
              ),
              if (canRemove)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline, color: AppColors.bata, size: 20),
                  onPressed: () => notifier.removeLine(index),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Product Selector Button
          InkWell(
            onTap: () => _showProductPicker(index, products),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.kertas,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.garis),
              ),
              child: Row(
                children: [
                  if (p != null)
                    ProductThumbnail(
                      imageUrl: p.imageUrl,
                      productName: p.name,
                      width: 32,
                      height: 32,
                      borderRadius: 6,
                    )
                  else
                    const Icon(Icons.inventory_2_outlined, color: AppColors.merahSosro, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: p == null
                        ? const Text(
                            'Ketuk untuk memilih produk...',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.abuTinta,
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: AppColors.tinta,
                                ),
                              ),
                              Text(
                                '${p.code} • ${p.rowsPerPallet} susun × ${p.boxesPerRow} dus (${p.boxesPerPallet} dus/palet)',
                                style: const TextStyle(fontSize: 11, color: AppColors.abuTinta),
                              ),
                            ],
                          ),
                  ),
                  const Icon(Icons.arrow_drop_down, color: AppColors.abuTinta),
                ],
              ),
            ),
          ),

          // Available stock indicator for Outbound
          if (isOutbound && p != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isOverStock ? AppColors.merahMuda : AppColors.kertas,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(
                    isOverStock ? Icons.error_outline : Icons.warehouse_outlined,
                    size: 16,
                    color: isOverStock ? AppColors.bata : AppColors.abuTinta,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Stok Gudang Saat Ini: ${stockSummary != null ? NumberFormatter.formatNumber(stockSummary.stockBoxes) : 0} Dus',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isOverStock ? AppColors.bata : AppColors.abuTinta,
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (p != null) ...[
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.garis),
            const SizedBox(height: 14),

            // Tally Steppers (Palet Penuh, Baris, Dus Lepas)
            Row(
              children: [
                Expanded(
                  child: _buildStepperField(
                    label: 'Palet Full',
                    unit: 'Palet',
                    value: line.fullPallets,
                    max: 9999,
                    onChanged: (val) => notifier.updateFullPallets(index, val),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStepperField(
                    label: 'Susun Lepas',
                    unit: 'Baris (<${p.rowsPerPallet})',
                    value: line.looseRows,
                    max: p.rowsPerPallet - 1,
                    onChanged: (val) => notifier.updateLooseRows(index, val),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStepperField(
                    label: 'Dus Lepas',
                    unit: 'Dus (<${p.boxesPerRow})',
                    value: line.looseBoxes,
                    max: p.boxesPerRow - 1,
                    onChanged: (val) => notifier.updateLooseBoxes(index, val),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Dynamic Live Formula Strip
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'RUMUS PERHITUNGAN SPC:',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.abuTinta,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '(( ${line.fullPallets} × ${p.rowsPerPallet} ) + ${line.looseRows}) × ${p.boxesPerRow} + ${line.looseBoxes} = ${NumberFormatter.formatNumber(line.totalBoxes)} Dus',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.tinta,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStepperField({
    required String label,
    required String unit,
    required int value,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return _EditableStepperField(
      label: label,
      unit: unit,
      value: value,
      max: max,
      onChanged: onChanged,
    );
  }
}

class _EditableStepperField extends StatefulWidget {
  final String label;
  final String unit;
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  const _EditableStepperField({
    required this.label,
    required this.unit,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  @override
  State<_EditableStepperField> createState() => _EditableStepperFieldState();
}

class _EditableStepperFieldState extends State<_EditableStepperField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.value}');
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        if (_controller.text.isEmpty) {
          _controller.text = '0';
          widget.onChanged(0);
        } else {
          final parsed = int.tryParse(_controller.text) ?? 0;
          final clamped = parsed > widget.max ? widget.max : (parsed < 0 ? 0 : parsed);
          _controller.text = '$clamped';
          widget.onChanged(clamped);
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant _EditableStepperField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && !_focusNode.hasFocus) {
      _controller.text = '${widget.value}';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _update(int newVal) {
    final clamped = newVal > widget.max ? widget.max : (newVal < 0 ? 0 : newVal);
    _controller.text = '$clamped';
    widget.onChanged(clamped);
  }

  @override
  Widget build(BuildContext context) {
    final val = widget.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.tinta,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          widget.unit,
          style: const TextStyle(fontSize: 10, color: AppColors.abuTinta),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.kertas,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.garis),
          ),
          child: Row(
            children: [
              InkWell(
                onTap: val > 0 ? () => _update(val - 1) : null,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Icon(
                    Icons.remove,
                    size: 16,
                    color: val > 0 ? AppColors.tinta : AppColors.garis,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.tinta,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 6),
                  ),
                  onChanged: (text) {
                    final parsed = int.tryParse(text) ?? 0;
                    final clamped = parsed > widget.max ? widget.max : (parsed < 0 ? 0 : parsed);
                    widget.onChanged(clamped);
                  },
                ),
              ),
              InkWell(
                onTap: val < widget.max ? () => _update(val + 1) : null,
                borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Icon(
                    Icons.add,
                    size: 16,
                    color: val < widget.max ? AppColors.tinta : AppColors.garis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
