import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/date_formatter.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/core/utils/transaction_filter.dart';
import 'package:spc_sosro/core/utils/transaction_location_parser.dart';
import 'package:spc_sosro/core/utils/validators.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/providers/dashboard_provider.dart';
import 'package:spc_sosro/providers/transaction_form_provider.dart';
import 'package:spc_sosro/widgets/app_button.dart';
import 'package:spc_sosro/widgets/app_text_field.dart';
import 'package:spc_sosro/widgets/confirm_dialog.dart';
import 'package:spc_sosro/widgets/empty_state.dart';
import 'package:spc_sosro/widgets/error_view.dart';
import 'package:spc_sosro/widgets/loading_view.dart';
import 'package:spc_sosro/widgets/status_chip.dart';

final adminSelectedTypeProvider = StateProvider.autoDispose<TransactionType?>(
  (ref) => null,
);
final adminSelectedStatusProvider =
    StateProvider.autoDispose<TransactionStatus?>((ref) => null);
final adminSearchQueryProvider = StateProvider.autoDispose<String>((ref) => '');
final adminDateRangeProvider = StateProvider.autoDispose<DateTimeRange?>(
  (ref) => null,
);

final adminTransactionsProvider =
    FutureProvider.autoDispose<List<StockTransaction>>((ref) async {
      final repo = ref.watch(transactionRepositoryProvider);
      final filterType = ref.watch(adminSelectedTypeProvider);
      final filterStatus = ref.watch(adminSelectedStatusProvider);
      final dateRange = ref.watch(adminDateRangeProvider);
      final search = ref.watch(adminSearchQueryProvider);

      final transactions = await repo.fetchTransactions(
        type: filterType,
        status: filterStatus,
        startDate: dateRange?.start,
        endDate: dateRange?.end,
        limit: 150,
      );

      return filterTransactions(
        transactions,
        searchQuery: search,
        status: filterStatus,
      );
    });

class AllTransactionsScreen extends ConsumerStatefulWidget {
  final TransactionType? initialType;

  const AllTransactionsScreen({super.key, this.initialType});

  @override
  ConsumerState<AllTransactionsScreen> createState() =>
      _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends ConsumerState<AllTransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null) {
      Future.microtask(() {
        ref.read(adminSelectedTypeProvider.notifier).state = widget.initialType;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final current = ref.read(adminDateRangeProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange:
          current ??
          DateTimeRange(
            start: DateTime.now().subtract(const Duration(days: 7)),
            end: DateTime.now(),
          ),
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
      ref.read(adminDateRangeProvider.notifier).state = picked;
    }
  }

  void _showVoidDialog(BuildContext context, StockTransaction tx) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.permukaan,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: AppColors.bata),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Batalkan Transaksi (Void)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.tinta,
                      ),
                    ),
                  ),
                ],
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Transaksi: ${tx.transactionNo}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppColors.tinta,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Total: ${NumberFormatter.formatNumber(tx.totalBoxes)} dus (${NumberFormatter.formatDecimal(tx.totalPalletEquivalent)} palet)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.abuTinta,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: reasonController,
                      label: 'Alasan Pembatalan',
                      hint: 'Minimal 10 karakter...',
                      maxLines: 3,
                      validator: Validators.validateCorrectionReason,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(ctx).pop(),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: AppColors.abuTinta),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.bata,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (formKey.currentState?.validate() ?? false) {
                            setDialogState(() => isSubmitting = true);
                            try {
                              await ref
                                  .read(transactionRepositoryProvider)
                                  .voidTransaction(
                                    transactionId: tx.id,
                                    reason: reasonController.text.trim(),
                                  );
                              if (context.mounted) {
                                Navigator.of(ctx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Transaksi berhasil dibatalkan (VOID).',
                                    ),
                                    backgroundColor: AppColors.bata,
                                  ),
                                );
                                ref.invalidate(adminTransactionsProvider);
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Gagal membatalkan transaksi: $e',
                                    ),
                                    backgroundColor: AppColors.bata,
                                  ),
                                );
                              }
                            } finally {
                              if (context.mounted) {
                                setDialogState(() => isSubmitting = false);
                              }
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Ya, Batalkan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteHistory(BuildContext context, StockTransaction tx) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Hapus Riwayat Transaksi',
      message:
          'Apakah Anda yakin ingin menghapus permanen transaksi ${tx.transactionNo}? '
          'Stok gudang akan dihitung ulang tanpa transaksi ini. Tindakan ini tidak dapat dibatalkan.',
      confirmText: 'Ya, Hapus Permanen',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(transactionRepositoryProvider).deleteTransaction(tx.id);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Riwayat transaksi ${tx.transactionNo} berhasil dihapus.',
            ),
            backgroundColor: AppColors.daun,
          ),
        );
        ref.invalidate(adminTransactionsProvider);
        ref.invalidate(dashboardProvider);
        ref.invalidate(stockSummaryProvider);
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus riwayat: $e'),
            backgroundColor: AppColors.bata,
          ),
        );
      }
    }
  }

  void _showDetailSheet(BuildContext context, StockTransaction tx) {
    final locInfo = TransactionLocationInfo.parse(tx.note);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.permukaan,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      tx.transactionNo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.tinta,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(status: tx.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Tanggal Transaksi: ${DateFormatter.formatDate(tx.transactionDate)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.tinta,
                ),
              ),
              Text(
                'Dicatat: ${DateFormatter.formatDateTime(tx.createdAt)} WIB',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.abuTinta,
                ),
              ),
              Text(
                'Operator: ${tx.operatorNameSnapshot}',
                style: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    locInfo.hasLocation
                        ? Icons.location_on_outlined
                        : Icons.location_off_outlined,
                    size: 15,
                    color: locInfo.hasLocation
                        ? AppColors.merahSosro
                        : AppColors.abuTinta,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      locInfo.hasLocation
                          ? 'Lokasi Blok: ${locInfo.displayBadgeText}'
                          : 'Lokasi Blok: Belum tercatat',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: locInfo.hasLocation
                            ? AppColors.merahSosro
                            : AppColors.abuTinta,
                      ),
                    ),
                  ),
                ],
              ),
              if (locInfo.extraNote != null &&
                  locInfo.extraNote!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Catatan: ${locInfo.extraNote}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: AppColors.tinta,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Divider(color: AppColors.garis),
              const SizedBox(height: 12),

              const Text(
                'Rincian Lembar Tally:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.tinta,
                ),
              ),
              const SizedBox(height: 8),

              if (tx.details.isEmpty)
                const Text(
                  'Tidak ada rincian produk.',
                  style: TextStyle(fontSize: 12, color: AppColors.abuTinta),
                )
              else
                ...tx.details.map((item) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.kertas,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.garis),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.productNameSnapshot,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: AppColors.tinta,
                                ),
                              ),
                              Text(
                                '${item.productCodeSnapshot} • ${item.fullPallets} palet + ${item.looseRows} baris + ${item.looseBoxes} dus',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.abuTinta,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${NumberFormatter.formatNumber(item.totalBoxes)} Dus',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.tinta,
                          ),
                        ),
                      ],
                    ),
                  );
                }),

              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.daunMuda,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Transaksi:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.daunTua,
                      ),
                    ),
                    Text(
                      '${NumberFormatter.formatNumber(tx.totalBoxes)} Dus (${NumberFormatter.formatDecimal(tx.totalPalletEquivalent)} Palet)',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppColors.daunTua,
                      ),
                    ),
                  ],
                ),
              ),

              if (tx.status == TransactionStatus.posted) ...[
                const SizedBox(height: 20),
                AppButton(
                  text: 'Batalkan Transaksi (Void)',
                  variant: AppButtonVariant.danger,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _showVoidDialog(context, tx);
                  },
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.bata,
                    side: const BorderSide(color: AppColors.bata),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.delete_forever_outlined, size: 19),
                  label: const Text(
                    'Hapus Riwayat Transaksi',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _deleteHistory(context, tx);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedType = ref.watch(adminSelectedTypeProvider);
    final selectedStatus = ref.watch(adminSelectedStatusProvider);
    final dateRange = ref.watch(adminDateRangeProvider);
    final transactionsAsync = ref.watch(adminTransactionsProvider);

    return Scaffold(
      backgroundColor: AppColors.kertas,
      appBar: AppBar(
        title: const Text(
          'Semua Transaksi Gudang',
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
          // Search & Filter Bar
          Container(
            color: AppColors.permukaan,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText:
                        'Cari no transaksi, produk, kode, operator, lokasi...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: AppColors.abuTinta,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 20,
                      color: AppColors.abuTinta,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              size: 18,
                              color: AppColors.abuTinta,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              ref
                                      .read(adminSearchQueryProvider.notifier)
                                      .state =
                                  '';
                              setState(() {});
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
                  onChanged: (val) {
                    ref.read(adminSearchQueryProvider.notifier).state = val;
                    setState(() {});
                  },
                ),
                const SizedBox(height: 10),

                // Type & Status Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip(
                        label: 'Semua Tipe',
                        isSelected: selectedType == null,
                        onSelected: () =>
                            ref.read(adminSelectedTypeProvider.notifier).state =
                                null,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Masuk',
                        isSelected: selectedType == TransactionType.stockIn,
                        color: AppColors.daun,
                        onSelected: () =>
                            ref.read(adminSelectedTypeProvider.notifier).state =
                                TransactionType.stockIn,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Keluar',
                        isSelected: selectedType == TransactionType.stockOut,
                        color: AppColors.biruTruk,
                        onSelected: () =>
                            ref.read(adminSelectedTypeProvider.notifier).state =
                                TransactionType.stockOut,
                      ),
                      const SizedBox(width: 12),
                      Container(width: 1, height: 22, color: AppColors.garis),
                      const SizedBox(width: 12),
                      _buildFilterChip(
                        label: 'Semua Status',
                        isSelected: selectedStatus == null,
                        color: AppColors.tinta,
                        onSelected: () =>
                            ref
                                    .read(adminSelectedStatusProvider.notifier)
                                    .state =
                                null,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Tercatat',
                        isSelected: selectedStatus == TransactionStatus.posted,
                        color: AppColors.daun,
                        onSelected: () =>
                            ref
                                    .read(adminSelectedStatusProvider.notifier)
                                    .state =
                                TransactionStatus.posted,
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Dibatalkan',
                        isSelected: selectedStatus == TransactionStatus.voided,
                        color: AppColors.bata,
                        onSelected: () =>
                            ref
                                    .read(adminSelectedStatusProvider.notifier)
                                    .state =
                                TransactionStatus.voided,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Date Filter Chips & Picker
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildDateChip(
                        label: 'Semua Tanggal',
                        isSelected: dateRange == null,
                        onTap: () {
                          ref.read(adminDateRangeProvider.notifier).state =
                              null;
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildDateChip(
                        label: 'Hari Ini',
                        isSelected:
                            dateRange != null &&
                            _isSameDay(dateRange.start, DateTime.now()) &&
                            _isSameDay(dateRange.end, DateTime.now()),
                        onTap: () {
                          final now = DateTime.now();
                          final today = DateTime(now.year, now.month, now.day);
                          ref.read(adminDateRangeProvider.notifier).state =
                              DateTimeRange(start: today, end: today);
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildDateChip(
                        label: '7 Hari',
                        isSelected:
                            dateRange != null &&
                            dateRange.duration.inDays >= 6 &&
                            dateRange.duration.inDays <= 7 &&
                            _isSameDay(dateRange.end, DateTime.now()),
                        onTap: () {
                          final now = DateTime.now();
                          final today = DateTime(now.year, now.month, now.day);
                          ref
                              .read(adminDateRangeProvider.notifier)
                              .state = DateTimeRange(
                            start: today.subtract(const Duration(days: 6)),
                            end: today,
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildDateChip(
                        label: dateRange != null
                            ? '${DateFormatter.formatDate(dateRange.start)} - ${DateFormatter.formatDate(dateRange.end)}'
                            : 'Pilih Tanggal',
                        isSelected: dateRange != null,
                        isCustomRange: true,
                        onTap: () => _pickDateRange(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.garis),

          // Transaction List
          Expanded(
            child: RefreshIndicator(
              color: AppColors.merahSosro,
              onRefresh: () async {
                ref.invalidate(adminTransactionsProvider);
              },
              child: transactionsAsync.when(
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return ListView(
                      children: const [
                        SizedBox(height: 80),
                        EmptyState(
                          title: 'Belum Ada Transaksi',
                          subtitle:
                              'Tidak ada data transaksi yang cocok dengan pencarian atau filter ini.',
                          icon: Icons.receipt_long_outlined,
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: transactions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final tx = transactions[index];
                      final isStockIn =
                          tx.transactionType == TransactionType.stockIn;
                      final locInfo = TransactionLocationInfo.parse(tx.note);

                      return Card(
                        color: AppColors.permukaan,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: AppColors.garis),
                        ),
                        child: InkWell(
                          onTap: () => _showDetailSheet(context, tx),
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isStockIn
                                                  ? AppColors.daunMuda
                                                  : AppColors.biruTrukMuda,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              isStockIn ? 'MASUK' : 'KELUAR',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: isStockIn
                                                    ? AppColors.daunTua
                                                    : AppColors.biruTruk,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              tx.transactionNo,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: 'monospace',
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.tinta,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    StatusChip(status: tx.status),
                                    const SizedBox(width: 2),
                                    SizedBox(
                                      width: 30,
                                      height: 30,
                                      child: IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        tooltip: 'Hapus Riwayat',
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                          color: AppColors.bata,
                                        ),
                                        onPressed: () =>
                                            _deleteHistory(context, tx),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),

                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Operator: ${tx.operatorNameSnapshot}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.tinta,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            DateFormatter.formatDate(
                                              tx.transactionDate,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.abuTinta,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '${NumberFormatter.formatNumber(tx.totalBoxes)} Dus',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.tinta,
                                          ),
                                        ),
                                        Text(
                                          '${NumberFormatter.formatDecimal(tx.totalPalletEquivalent)} palet',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.abuTinta,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (tx.details.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    tx.details
                                        .map((d) => d.productNameSnapshot)
                                        .join(', '),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.tinta,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: locInfo.hasLocation
                                        ? AppColors.merahMuda
                                        : AppColors.kertas,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: locInfo.hasLocation
                                          ? AppColors.merahSosro.withValues(
                                              alpha: 0.25,
                                            )
                                          : AppColors.garis,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        locInfo.hasLocation
                                            ? Icons.location_on_outlined
                                            : Icons.location_off_outlined,
                                        size: 13,
                                        color: locInfo.hasLocation
                                            ? AppColors.merahSosro
                                            : AppColors.abuTinta,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          locInfo.displayBadgeText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: locInfo.hasLocation
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: locInfo.hasLocation
                                                ? AppColors.merahSosro
                                                : AppColors.abuTinta,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (locInfo.extraNote != null &&
                                    locInfo.extraNote!.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.kertas,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      locInfo.extraNote!,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.abuTinta,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () =>
                    const LoadingView(message: 'Memuat data transaksi...'),
                error: (err, _) => ErrorView(
                  message: err.toString(),
                  onRetry: () => ref.invalidate(adminTransactionsProvider),
                ),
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
    required VoidCallback onSelected,
    Color color = AppColors.daun,
  }) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.white : AppColors.tinta,
        ),
      ),
      selected: isSelected,
      selectedColor: color,
      backgroundColor: AppColors.kertas,
      side: BorderSide(color: isSelected ? color : AppColors.garis),
      onSelected: (_) => onSelected(),
    );
  }

  Widget _buildDateChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    bool isCustomRange = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.merahMuda : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.merahSosro : AppColors.garis,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isCustomRange) ...[
              Icon(
                Icons.calendar_month,
                size: 14,
                color: isSelected ? AppColors.merahSosro : AppColors.abuTinta,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? AppColors.merahSosro : AppColors.tinta,
              ),
            ),
            if (isSelected && isCustomRange) ...[
              const SizedBox(width: 4),
              InkWell(
                onTap: () =>
                    ref.read(adminDateRangeProvider.notifier).state = null,
                child: const Icon(
                  Icons.close,
                  size: 13,
                  color: AppColors.merahSosro,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
