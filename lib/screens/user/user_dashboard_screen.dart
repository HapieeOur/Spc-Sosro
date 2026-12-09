import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/date_formatter.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/models/stock_summary.dart';
import 'package:spc_sosro/providers/auth_provider.dart';
import 'package:spc_sosro/providers/dashboard_provider.dart';
import 'package:spc_sosro/providers/products_provider.dart';
import 'package:spc_sosro/widgets/empty_state.dart';
import 'package:spc_sosro/widgets/loading_view.dart';
import 'package:spc_sosro/widgets/pallet_meter.dart';
import 'package:spc_sosro/widgets/product_thumbnail.dart';
import 'package:spc_sosro/widgets/stock_detail_sheet.dart';

final userStockSearchQueryProvider = StateProvider.autoDispose<String>((ref) => '');

class UserDashboardScreen extends ConsumerWidget {
  const UserDashboardScreen({super.key});

  String _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final dashboardAsync = ref.watch(dashboardProvider);
    final stockSummariesAsync = ref.watch(stockSummaryProvider);
    final productsAsync = ref.watch(activeProductsProvider);
    final productImages = productsAsync.maybeWhen(
      data: (list) => {for (final p in list) p.id: p.imageUrl},
      orElse: () => <String, String?>{},
    );
    final searchQuery = ref.watch(userStockSearchQueryProvider).toLowerCase().trim();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FA),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: AppColors.merahSosro,
                onRefresh: () async {
                  ref.invalidate(dashboardProvider);
                  ref.invalidate(stockSummaryProvider);
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Top Hero Header with Sosro Red Brand Gradient
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.merahTua, AppColors.merahSosro],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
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
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Image.asset(
                                        'assets/images/sosro_logo.png',
                                        height: 22,
                                        errorBuilder: (context, error, stackTrace) => const Icon(
                                          Icons.local_drink,
                                          color: AppColors.merahSosro,
                                          size: 22,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'PT SINAR SOSRO',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        Text(
                                          'Warehouse Management System',
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    DateFormatter.formatDate(DateTime.now()),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                              '${_getTimeGreeting()},',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              profile?.fullName ?? 'Operator Lapangan',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Silakan periksa stok gudang atau catat mutasi tally di bawah.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 2. Shift Activity Today (Masuk vs Keluar)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: dashboardAsync.when(
                          loading: () => const SizedBox(
                            height: 80,
                            child: Center(
                              child: CircularProgressIndicator(color: AppColors.merahSosro),
                            ),
                          ),
                          error: (err, stack) => const SizedBox.shrink(),
                          data: (data) {
                            return Row(
                              children: [
                                Expanded(
                                  child: _buildShiftCard(
                                    title: 'Masuk Hari Ini',
                                    boxes: data.todayInBoxes,
                                    pallets: data.todayInPalletEquivalent,
                                    color: AppColors.daun,
                                    bgColor: AppColors.daunMuda,
                                    icon: Icons.arrow_downward_rounded,
                                    onTap: () => context.push('/user/history?type=in'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildShiftCard(
                                    title: 'Keluar Hari Ini',
                                    boxes: data.todayOutBoxes,
                                    pallets: data.todayOutPalletEquivalent,
                                    color: AppColors.merahSosro,
                                    bgColor: AppColors.merahMuda,
                                    icon: Icons.arrow_upward_rounded,
                                    onTap: () => context.push('/user/history?type=out'),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),

                      // 3. Monitor Stok Gudang Section
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Monitor Stok Produk Gudang',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.tinta,
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                ref.invalidate(stockSummaryProvider);
                              },
                              borderRadius: BorderRadius.circular(6),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.refresh, size: 20, color: AppColors.abuTinta),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Search bar
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Cari kode atau nama produk Sosro...',
                            hintStyle: const TextStyle(fontSize: 13, color: AppColors.abuTinta),
                            prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.abuTinta),
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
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
                            ref.read(userStockSearchQueryProvider.notifier).state = val;
                          },
                        ),
                      ),

                      // Stock Products List
                      stockSummariesAsync.when(
                        loading: () => const Padding(
                          padding: EdgeInsets.all(32),
                          child: LoadingView(message: 'Memuat data stok gudang...'),
                        ),
                        error: (err, _) => Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(child: Text('Gagal memuat stok: $err')),
                        ),
                        data: (summaries) {
                          var list = summaries;
                          if (searchQuery.isNotEmpty) {
                            list = list.where((s) {
                              return s.code.toLowerCase().contains(searchQuery) ||
                                  s.name.toLowerCase().contains(searchQuery);
                            }).toList();
                          }

                          if (list.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 36),
                              child: EmptyState(
                                icon: Icons.inventory_2_outlined,
                                title: 'Produk Tidak Ditemukan',
                                subtitle: 'Tidak ada data produk yang cocok dengan pencarian Anda.',
                              ),
                            );
                          }

                          return ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: list.length,
                            separatorBuilder: (_, index) => const SizedBox(height: 12),
                            itemBuilder: (context, idx) {
                              final item = list[idx];
                              return _buildProductStockCard(
                                context,
                                ref,
                                item,
                                productImages[item.productId],
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 4. Fixed Tactile Bottom Action Bar (Barang Masuk & Keluar)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(top: BorderSide(color: AppColors.garis)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.daun,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_downward_rounded, size: 22),
                          label: const Text(
                            'Barang Masuk',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            context.push('/user/transaction/new?type=in');
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.merahSosro,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_upward_rounded, size: 22),
                          label: const Text(
                            'Barang Keluar',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            context.push('/user/transaction/new?type=out');
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShiftCard({
    required String title,
    required int boxes,
    required double pallets,
    required Color color,
    required Color bgColor,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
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
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.abuTinta,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${NumberFormatter.formatNumber(boxes)} Dus',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '≈ ${NumberFormatter.formatDecimal(pallets)} Palet',
                  style: const TextStyle(fontSize: 11, color: AppColors.abuTinta),
                ),
                Icon(Icons.arrow_forward_ios_rounded, size: 10, color: color.withValues(alpha: 0.6)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductStockCard(
    BuildContext context,
    WidgetRef ref,
    StockSummary stock, [
    String? imageUrl,
  ]) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        StockDetailSheet.show(
          context,
          items: [stock],
          productImages: {stock.productId: imageUrl},
          title: stock.name,
          subtitle:
              '${NumberFormatter.formatNumber(stock.stockBoxes)} dus • ${stock.fullPallets} palet utuh',
          loadBlockBreakdown: (item) => loadProductBlockBreakdown(ref, item),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: stock.isLowStock ? AppColors.kuningMarka : AppColors.garis,
            width: stock.isLowStock ? 1.5 : 1,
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
          // Row 1: Thumbnail, Code & Name + Stock Boxes
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductThumbnail(
                imageUrl: imageUrl,
                productName: stock.name,
                width: 44,
                height: 44,
                borderRadius: 10,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.merahMuda,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        stock.code,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                          color: AppColors.merahSosro,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      stock.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.tinta,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${stock.rowsPerPallet} susun × ${stock.boxesPerRow} dus (${stock.boxesPerPallet} dus/palet)',
                      style: const TextStyle(fontSize: 11, color: AppColors.abuTinta),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${NumberFormatter.formatNumber(stock.stockBoxes)} Dus',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: stock.isLowStock ? AppColors.teksPeringatan : AppColors.tinta,
                    ),
                  ),
                  if (stock.isLowStock)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.kuningMarkaMuda,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'STOK RENDAH',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: AppColors.teksPeringatan,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.garis),
          const SizedBox(height: 10),

          // Row 2: Breakdown (Palet, Baris, Dus Lepas)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildTallyBreakdownUnit('Palet Penuh', '${stock.fullPallets} Palet'),
              const Text('•', style: TextStyle(color: AppColors.garis)),
              _buildTallyBreakdownUnit('Baris Sisa', '${stock.looseRows} Susun'),
              const Text('•', style: TextStyle(color: AppColors.garis)),
              _buildTallyBreakdownUnit('Dus Lepas', '${stock.looseBoxes} Dus'),
            ],
          ),
          const SizedBox(height: 12),

          // Row 3: Visual Pallet Meter
          PalletMeter(
            totalBoxes: stock.stockBoxes,
            rowsPerPallet: stock.rowsPerPallet,
            boxesPerRow: stock.boxesPerRow,
            minBoxes: stock.minStockBoxes,
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildTallyBreakdownUnit(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.abuTinta)),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.tinta),
        ),
      ],
    );
  }
}
