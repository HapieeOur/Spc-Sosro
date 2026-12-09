import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/date_formatter.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/core/utils/transaction_date_grouper.dart';
import 'package:spc_sosro/core/utils/transaction_filter.dart';
import 'package:spc_sosro/core/utils/transaction_location_parser.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/providers/auth_provider.dart';
import 'package:spc_sosro/providers/transaction_form_provider.dart';
import 'package:spc_sosro/widgets/empty_state.dart';
import 'package:spc_sosro/widgets/loading_view.dart';
import 'package:spc_sosro/widgets/status_chip.dart';
import 'package:spc_sosro/widgets/transaction_date_group_card.dart';

final operatorHistoryFilterTypeProvider = StateProvider.autoDispose<TransactionType?>((ref) => null);
final operatorHistorySearchProvider = StateProvider.autoDispose<String>((ref) => '');
final operatorHistoryDateRangeProvider = StateProvider.autoDispose<DateTimeRange?>((ref) => null);

final operatorTransactionsProvider = FutureProvider.autoDispose<List<StockTransaction>>((ref) async {
  final repo = ref.watch(transactionRepositoryProvider);
  final profile = ref.watch(currentProfileProvider);
  final filterType = ref.watch(operatorHistoryFilterTypeProvider);
  final dateRange = ref.watch(operatorHistoryDateRangeProvider);
  final search = ref.watch(operatorHistorySearchProvider).toLowerCase().trim();

  if (profile == null) return [];

  final transactions = await repo.fetchTransactions(
    operatorId: profile.id,
    type: filterType,
    startDate: dateRange?.start,
    endDate: dateRange?.end,
    limit: 100,
  );

  return filterTransactions(transactions, searchQuery: search);
});

class TransactionHistoryScreen extends ConsumerStatefulWidget {
  final TransactionType? initialType;

  const TransactionHistoryScreen({super.key, this.initialType});

  @override
  ConsumerState<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends ConsumerState<TransactionHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _expandedDateKeys = <String>{};

  void _toggleDateGroup(String dateKey) {
    setState(() {
      if (_expandedDateKeys.contains(dateKey)) {
        _expandedDateKeys.remove(dateKey);
      } else {
        _expandedDateKeys.add(dateKey);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null) {
      Future.microtask(() {
        ref.read(operatorHistoryFilterTypeProvider.notifier).state = widget.initialType;
      });
    }
  }

  @override
  void didUpdateWidget(covariant TransactionHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialType != oldWidget.initialType) {
      ref.read(operatorHistoryFilterTypeProvider.notifier).state = widget.initialType;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final current = ref.read(operatorHistoryDateRangeProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: current ??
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
      ref.read(operatorHistoryDateRangeProvider.notifier).state = picked;
    }
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(operatorTransactionsProvider);
    final selectedType = ref.watch(operatorHistoryFilterTypeProvider);
    final dateRange = ref.watch(operatorHistoryDateRangeProvider);
    final searchQuery = ref.watch(operatorHistorySearchProvider);

    String titleText = 'Riwayat Transaksi';
    if (selectedType == TransactionType.stockIn) {
      titleText = 'Riwayat Barang Masuk';
    } else if (selectedType == TransactionType.stockOut) {
      titleText = 'Riwayat Barang Keluar';
    }

    return Scaffold(
      backgroundColor: AppColors.kertas,
      appBar: AppBar(
        title: Text(
          titleText,
          style: const TextStyle(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Field (Search Nama / Kode / No. Transaksi)
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Cari nama produk, kode, atau no transaksi...',
                    hintStyle: const TextStyle(fontSize: 13, color: AppColors.abuTinta),
                    prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.abuTinta),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18, color: AppColors.abuTinta),
                            onPressed: () {
                              _searchController.clear();
                              ref.read(operatorHistorySearchProvider.notifier).state = '';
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
                    ref.read(operatorHistorySearchProvider.notifier).state = val;
                    setState(() {});
                  },
                ),
                const SizedBox(height: 10),

                // Type Filter Chips (Semua, Barang Masuk, Barang Keluar)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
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
                        icon: Icons.south_west_rounded,
                        color: AppColors.daun,
                        onTap: () {
                          ref.read(operatorHistoryFilterTypeProvider.notifier).state =
                              TransactionType.stockIn;
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Barang Keluar',
                        isSelected: selectedType == TransactionType.stockOut,
                        icon: Icons.north_east_rounded,
                        color: AppColors.merahSosro,
                        onTap: () {
                          ref.read(operatorHistoryFilterTypeProvider.notifier).state =
                              TransactionType.stockOut;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Date Filter Chips & Picker
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildDateChip(
                        label: 'Semua Tanggal',
                        isSelected: dateRange == null,
                        onTap: () {
                          ref.read(operatorHistoryDateRangeProvider.notifier).state = null;
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildDateChip(
                        label: 'Hari Ini',
                        isSelected: dateRange != null &&
                            _isSameDay(dateRange.start, DateTime.now()) &&
                            _isSameDay(dateRange.end, DateTime.now()),
                        onTap: () {
                          final now = DateTime.now();
                          final today = DateTime(now.year, now.month, now.day);
                          ref.read(operatorHistoryDateRangeProvider.notifier).state =
                              DateTimeRange(start: today, end: today);
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildDateChip(
                        label: '7 Hari',
                        isSelected: dateRange != null &&
                            dateRange.duration.inDays >= 6 &&
                            dateRange.duration.inDays <= 7 &&
                            _isSameDay(dateRange.end, DateTime.now()),
                        onTap: () {
                          final now = DateTime.now();
                          final today = DateTime(now.year, now.month, now.day);
                          ref.read(operatorHistoryDateRangeProvider.notifier).state =
                              DateTimeRange(start: today.subtract(const Duration(days: 6)), end: today);
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildDateChip(
                        label: dateRange != null
                            ? '${DateFormatter.formatDate(dateRange.start)} - ${DateFormatter.formatDate(dateRange.end)}'
                            : 'Pilih Tanggal 📅',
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
                          icon: Icons.history_rounded,
                          title: 'Tidak Ada Transaksi',
                          subtitle: 'Belum ada transaksi yang sesuai dengan filter atau pencarian Anda.',
                        ),
                      ],
                    );
                  }

                  final groups = groupTransactionsByDate(transactions);
                  final isSearching = searchQuery.trim().isNotEmpty;

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: groups.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 12),
                    itemBuilder: (context, idx) {
                      final group = groups[idx];
                      final isExpanded =
                          isSearching || _expandedDateKeys.contains(group.dateKey);

                      return TransactionDateGroupCard(
                        group: group,
                        isExpanded: isExpanded,
                        onToggle: () => _toggleDateGroup(group.dateKey),
                        itemBuilder: _buildTransactionCard,
                      );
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

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    IconData? icon,
    Color? color,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? (color ?? AppColors.merahSosro) : AppColors.kertas,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? (color ?? AppColors.merahSosro) : AppColors.garis,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : (color ?? AppColors.tinta),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.tinta,
              ),
            ),
          ],
        ),
      ),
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
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? (isCustomRange ? AppColors.merahMuda : const Color(0xFFF1F5F9))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? (isCustomRange ? AppColors.merahSosro : AppColors.abuTinta)
                : AppColors.garis,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? (isCustomRange ? AppColors.merahSosro : AppColors.tinta)
                : AppColors.abuTinta,
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionCard(BuildContext context, StockTransaction tx) {
    final isIn = tx.transactionType == TransactionType.stockIn;
    final color = isIn ? AppColors.daun : AppColors.merahSosro;
    final locInfo = TransactionLocationInfo.parse(tx.note);

    return InkWell(
      onTap: () => context.push('/user/transaction/${tx.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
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
            // Row 1: Header (Badge Type, Transaction No, Status)
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isIn ? AppColors.daunMuda : AppColors.merahMuda,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          isIn ? Icons.south_west_rounded : Icons.north_east_rounded,
                          color: color,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tx.transactionNo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppColors.tinta,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip(status: tx.status),
              ],
            ),
            const SizedBox(height: 10),

            // Row 2: Quantity Summary
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${NumberFormatter.formatNumber(tx.totalBoxes)} Dus',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    Text(
                      '≈ ${NumberFormatter.formatDecimal(tx.totalPalletEquivalent)} Palet Utuh',
                      style: const TextStyle(fontSize: 11, color: AppColors.abuTinta),
                    ),
                  ],
                ),
                Text(
                  DateFormatter.formatTransactionDateTime(
                    tx.transactionDate,
                    tx.createdAt,
                  ),
                  style: const TextStyle(fontSize: 12, color: AppColors.abuTinta),
                ),
              ],
            ),

            // Row 3: Product names snapshot
            if (tx.details.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                tx.details.map((d) => d.productName).join(', '),
                style: const TextStyle(fontSize: 11.5, color: AppColors.tinta, fontWeight: FontWeight.w500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: locInfo.hasLocation ? AppColors.merahMuda : AppColors.kertas,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: locInfo.hasLocation
                      ? AppColors.merahSosro.withValues(alpha: 0.25)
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

            if (locInfo.extraNote != null && locInfo.extraNote!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.kertas,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  locInfo.extraNote!,
                  style: const TextStyle(fontSize: 11, color: AppColors.abuTinta, fontStyle: FontStyle.italic),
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
