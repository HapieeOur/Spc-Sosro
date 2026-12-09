import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/date_formatter.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/models/stock_transaction_detail.dart';
import 'package:spc_sosro/providers/transaction_form_provider.dart';
import 'package:spc_sosro/widgets/loading_view.dart';
import 'package:spc_sosro/widgets/status_chip.dart';

final transactionDetailProvider =
    FutureProvider.autoDispose.family<StockTransaction, String>((ref, id) async {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.fetchTransactionById(id);
});

class TransactionDetailScreen extends ConsumerWidget {
  final String transactionId;

  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txAsync = ref.watch(transactionDetailProvider(transactionId));

    return Scaffold(
      backgroundColor: AppColors.kertas,
      appBar: AppBar(
        title: const Text(
          'Detail Lembar Tally',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: AppColors.tinta,
          ),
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
      body: txAsync.when(
        loading: () => const LoadingView(message: 'Memuat data transaksi...'),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: AppColors.bata),
                const SizedBox(height: 12),
                Text(
                  'Gagal memuat transaksi: $err',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.tinta),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.invalidate(transactionDetailProvider(transactionId)),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (tx) {
          final isIn = tx.transactionType == TransactionType.stockIn;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Nota Transaksi
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.garis),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: isIn ? AppColors.daunMuda : AppColors.merahMuda,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isIn ? Icons.move_to_inbox_rounded : Icons.outbox_rounded,
                                  size: 16,
                                  color: isIn ? AppColors.daunTua : AppColors.merahSosro,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isIn ? 'BARANG MASUK' : 'BARANG KELUAR',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: isIn ? AppColors.daunTua : AppColors.merahSosro,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusChip(status: tx.status),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        tx.transactionNo,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.tinta,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormatter.formatTransactionDateTime(
                          tx.transactionDate,
                          tx.createdAt,
                        ),
                        style: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: AppColors.garis),
                      const SizedBox(height: 12),
                      _buildMetaRow('Petugas / Operator', tx.operatorNameSnapshot, Icons.badge_outlined),
                      const SizedBox(height: 8),
                      if (tx.note != null && tx.note!.isNotEmpty) ...[
                        _buildMetaRow('Catatan / Surat Jalan', tx.note!, Icons.receipt_long_outlined),
                        const SizedBox(height: 8),
                      ],
                      _buildMetaRow('ID Request Idempoten', tx.clientRequestId, Icons.fingerprint_outlined),
                    ],
                  ),
                ),

                // Voided Info Card
                if (tx.status == TransactionStatus.voided) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.merahMuda,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.bata.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, size: 20, color: AppColors.bata),
                            SizedBox(width: 8),
                            Text(
                              'TRANSAKSI DIBATALKAN (VOID)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppColors.bata,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Alasan: ${tx.voidReason ?? "-"}',
                          style: const TextStyle(fontSize: 13, color: AppColors.tinta),
                        ),
                        if (tx.voidedAt != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Waktu Batal: ${DateFormatter.formatDateTime(tx.voidedAt!)}',
                            style: const TextStyle(fontSize: 11, color: AppColors.abuTinta),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),
                const Text(
                  'Daftar Produk yang Dihitung',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.tinta,
                  ),
                ),
                const SizedBox(height: 12),

                // Details List
                for (final item in tx.details) ...[
                  _buildDetailItemCard(item),
                  const SizedBox(height: 12),
                ],

                const SizedBox(height: 12),

                // Grand Total Box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isIn ? AppColors.daunMuda : AppColors.kuningMarkaMuda,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isIn
                          ? AppColors.daun.withValues(alpha: 0.3)
                          : AppColors.kuningMarka.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'TOTAL KESELURUHAN ${isIn ? "MASUK" : "KELUAR"}:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isIn ? AppColors.daunTua : AppColors.teksPeringatan,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Ekuivalen: ${NumberFormatter.formatDecimal(tx.totalPalletEquivalent)} Palet',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isIn ? AppColors.daunTua : AppColors.teksPeringatan,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${NumberFormatter.formatNumber(tx.totalBoxes)} Dus',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: isIn ? AppColors.daunTua : AppColors.teksPeringatan,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMetaRow(String label, String value, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.abuTinta),
        const SizedBox(width: 8),
        Text('$label:', style: const TextStyle(fontSize: 12, color: AppColors.abuTinta)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.tinta,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailItemCard(StockTransactionDetail item) {
    return Container(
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
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.merahMuda,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.productCodeSnapshot,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    color: AppColors.merahSosro,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.productNameSnapshot,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.tinta,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${NumberFormatter.formatNumber(item.totalBoxes)} Dus',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppColors.tinta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Snapshot Konfigurasi: ${item.rowsPerPalletSnapshot} susun × ${item.boxesPerRowSnapshot} dus per susun',
            style: const TextStyle(fontSize: 11, color: AppColors.abuTinta),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.kertas,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildCountUnit('Palet Penuh', '${item.fullPallets} Palet'),
                const Text('|', style: TextStyle(color: AppColors.garis)),
                _buildCountUnit('Susun Lepas', '${item.looseRows} Baris'),
                const Text('|', style: TextStyle(color: AppColors.garis)),
                _buildCountUnit('Dus Lepas', '${item.looseBoxes} Dus'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountUnit(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.abuTinta)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.tinta)),
      ],
    );
  }
}

