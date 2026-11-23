import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/date_formatter.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/providers/auth_provider.dart';
import 'package:spc_sosro/providers/transaction_form_provider.dart';
import 'package:spc_sosro/widgets/empty_state.dart';
import 'package:spc_sosro/widgets/loading_view.dart';
import 'package:spc_sosro/widgets/status_chip.dart';

final operatorHistoryFilterTypeProvider = StateProvider.autoDispose<TransactionType?>((ref) => null);
final operatorHistorySearchProvider = StateProvider.autoDispose<String>((ref) => '');

final operatorTransactionsProvider = FutureProvider.autoDispose<List<StockTransaction>>((ref) async {
  final repo = ref.watch(transactionRepositoryProvider);
  final profile = ref.watch(currentProfileProvider);
  final filterType = ref.watch(operatorHistoryFilterTypeProvider);
  final search = ref.watch(operatorHistorySearchProvider).toLowerCase().trim();

  if (profile == null) return [];

  final transactions = await repo.fetchTransactions(
    operatorId: profile.id,
    type: filterType,
    limit: 100,
  );

  if (search.isEmpty) return transactions;

  return transactions.where((t) {
    return t.transactionNo.toLowerCase().contains(search) ||
        (t.note?.toLowerCase().contains(search) ?? false);
  }).toList();
});

class TransactionHistoryScreen extends ConsumerWidget {
  const TransactionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(operatorTransactionsProvider);
    final selectedType = ref.watch(operatorHistoryFilterTypeProvider);

    return Scaffold(
      backgroundColor: AppColors.kertas,
      appBar: AppBar(
        title: const Text(
          'Riwayat Transaksi Saya',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: AppColors.tinta,
          ),
        ),
        backgroundColor: AppColors.permukaan,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: Column(
        children: [
          // Filter & Search Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            color: AppColors.permukaan,
            child: Column(
              children: [
                // Search Field
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Cari nomor transaksi / catatan...',
                    hintStyle: const TextStyle(fontSize: 13, color: AppColors.abuTinta),
                    prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.abuTinta),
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
                  onChanged: (val) {
                    ref.read(operatorHistorySearchProvider.notifier).state = val;
                  },
                ),
                const SizedBox(height: 10),

                // Type Filter Chips
                Row(
                  children: [
                    _buildFilterChip(
                      label: 'Semua',
                      isSelected: selectedType == null,
                      onTap: () {
                        ref.read(operatorHistoryFilterTypeProvider.notifier).state = null;
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: 'Barang Masuk',
                      isSelected: selectedType == TransactionType.stockIn,
                      onTap: () {
                        ref.read(operatorHistoryFilterTypeProvider.notifier).state =
                            TransactionType.stockIn;
                      },
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      label: 'Barang Keluar',
                      isSelected: selectedType == TransactionType.stockOut,
                      onTap: () {
                        ref.read(operatorHistoryFilterTypeProvider.notifier).state =
                            TransactionType.stockOut;
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.garis),

          // Transactions List
          Expanded(
            child: RefreshIndicator(
              color: AppColors.merahSosro,
              onRefresh: () async {
                ref.invalidate(operatorTransactionsProvider);
              },
              child: transactionsAsync.when(
                loading: () => const LoadingView(message: 'Memuat riwayat transaksi...'),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Gagal memuat riwayat: $err'),
                  ),
                ),
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return ListView(
                      children: const [
                        SizedBox(height: 80),
                        EmptyState(
                          icon: Icons.receipt_long_outlined,
                          title: 'Belum Ada Transaksi',
                          subtitle: 'Transaksi tally barang masuk atau keluar yang Anda catat akan tersimpan di sini.',
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: transactions.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final tx = transactions[index];
                      return _buildTransactionCard(context, tx);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.merahSosro : AppColors.kertas,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.merahSosro : AppColors.garis,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.tinta,
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionCard(BuildContext context, StockTransaction tx) {
    final isIn = tx.transactionType == TransactionType.stockIn;

    return InkWell(
      onTap: () {
        context.push('/user/transaction/${tx.id}');
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.garis),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isIn ? AppColors.daunMuda : AppColors.merahMuda,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isIn ? Icons.move_to_inbox_rounded : Icons.outbox_rounded,
                            size: 14,
                            color: isIn ? AppColors.daunTua : AppColors.merahSosro,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isIn ? 'MASUK' : 'KELUAR',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: isIn ? AppColors.daunTua : AppColors.merahSosro,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tx.transactionNo,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: AppColors.tinta,
                      ),
                    ),
                  ],
                ),
                StatusChip(status: tx.status),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormatter.formatDateTime(tx.transactionDate),
                  style: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
                ),
                Text(
                  '${NumberFormatter.formatNumber(tx.totalBoxes)} Dus (${NumberFormatter.formatDecimal(tx.totalPalletEquivalent)} Palet)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: isIn ? AppColors.daunTua : AppColors.merahSosro,
                  ),
                ),
              ],
            ),
            if (tx.note != null && tx.note!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.kertas,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Ref: ${tx.note}',
                  style: const TextStyle(fontSize: 11, color: AppColors.abuTinta),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
