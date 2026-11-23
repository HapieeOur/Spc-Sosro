import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/date_formatter.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/models/product.dart';
import 'package:spc_sosro/models/stock_summary.dart';
import 'package:spc_sosro/providers/auth_provider.dart';
import 'package:spc_sosro/providers/dashboard_provider.dart';
import 'package:spc_sosro/providers/products_provider.dart';
import 'package:spc_sosro/providers/transaction_form_provider.dart';
import 'package:spc_sosro/widgets/app_button.dart';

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
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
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
                            leading: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.merahMuda,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Text(
                                  product.code,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: AppColors.merahSosro,
                                  ),
                                ),
                              ),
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
                                const Text('Tanggal & Waktu:',
                                    style: TextStyle(fontSize: 12, color: AppColors.abuTinta)),
                                Text(
                                  DateFormatter.formatDateTime(DateTime.now()),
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
                            if (formState.note.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Catatan / No. SJ:',
                                      style: TextStyle(fontSize: 12, color: AppColors.abuTinta)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      formState.note,
                                      textAlign: TextAlign.end,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.tinta),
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
                      for (int i = 0; i < formState.lines.length; i++) ...[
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
    final p = line.product!;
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

                      // Input Catatan / No SJ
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
                            const Text(
                              'Referensi / Surat Jalan (Opsional)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: AppColors.tinta,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _noteController,
                              decoration: InputDecoration(
                                hintText: 'Contoh: SJ-2026/04/8892 - Truk B 9123 SOS',
                                hintStyle: const TextStyle(fontSize: 13, color: AppColors.abuTinta),
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(color: AppColors.garis),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(color: AppColors.garis),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(color: AppColors.merahSosro, width: 1.5),
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              ),
                              onChanged: (val) {
                                ref
                                    .read(transactionFormFamily(widget.type).notifier)
                                    .setNote(val);
                              },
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.tinta,
          ),
          maxLines: 1,
        ),
        Text(
          unit,
          style: const TextStyle(fontSize: 10, color: AppColors.abuTinta),
          maxLines: 1,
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
                onTap: value > 0 ? () => onChanged(value - 1) : null,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Icon(
                    Icons.remove,
                    size: 16,
                    color: value > 0 ? AppColors.tinta : AppColors.garis,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.tinta,
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: value < max ? () => onChanged(value + 1) : null,
                borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Icon(
                    Icons.add,
                    size: 16,
                    color: value < max ? AppColors.tinta : AppColors.garis,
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
