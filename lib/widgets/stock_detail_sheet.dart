import 'package:flutter/material.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/models/stock_summary.dart';
import 'package:spc_sosro/widgets/product_thumbnail.dart';

/// Panel "kotak panjang" berisi rincian stok fisik per produk.
/// Dipakai dari dashboard admin ketika card stok fisik diklik.
class StockDetailSheet extends StatefulWidget {
  final List<StockSummary> items;
  final Map<String, String?> productImages;
  final String title;
  final String? subtitle;

  const StockDetailSheet({
    super.key,
    required this.items,
    required this.productImages,
    this.title = 'Stok Fisik Gudang',
    this.subtitle,
  });

  static Future<void> show(
    BuildContext context, {
    required List<StockSummary> items,
    required Map<String, String?> productImages,
    String title = 'Stok Fisik Gudang',
    String? subtitle,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StockDetailSheet(
        items: items,
        productImages: productImages,
        title: title,
        subtitle: subtitle,
      ),
    );
  }

  @override
  State<StockDetailSheet> createState() => _StockDetailSheetState();
}

class _StockDetailSheetState extends State<StockDetailSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<StockSummary> get _filteredItems {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return widget.items;
    return widget.items.where((item) {
      return item.name.toLowerCase().contains(query) ||
          item.code.toLowerCase().contains(query);
    }).toList();
  }

  double _palletEquivalent(StockSummary item) {
    if (item.boxesPerPallet <= 0) return 0;
    return item.stockBoxes / item.boxesPerPallet;
  }

  void _showItemDetail(StockSummary item) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              ProductThumbnail(
                imageUrl: widget.productImages[item.productId],
                productName: item.name,
                width: 54,
                height: 54,
                borderRadius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.tinta,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.code,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.merahSosro,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow(
                  'Stok Fisik',
                  '${NumberFormatter.formatNumber(item.stockBoxes)} dus',
                ),
                _buildDetailRow(
                  'Ekuivalen Palet',
                  '≈ ${NumberFormatter.formatDecimal(_palletEquivalent(item))} palet',
                ),
                _buildDetailRow('Palet Penuh', '${item.fullPallets} palet'),
                _buildDetailRow('Baris Sisa', '${item.looseRows} baris'),
                _buildDetailRow('Dus Lepas', '${item.looseBoxes} dus'),
                _buildDetailRow('Isi per Palet', '${item.boxesPerPallet} dus'),
                _buildDetailRow('Batas Minimum', '${item.minStockBoxes} dus'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'Tutup',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.merahSosro,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.abuTinta),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.tinta,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalBoxes = widget.items.fold<int>(
      0,
      (sum, item) => sum + item.stockBoxes,
    );
    final totalPallets = widget.items.fold<int>(
      0,
      (sum, item) => sum + item.fullPallets,
    );
    final filtered = _filteredItems;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.9,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.permukaan,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.garis,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.merahMuda,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.inventory_2_outlined,
                      size: 22,
                      color: AppColors.merahSosro,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.tinta,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.subtitle ??
                              '${NumberFormatter.formatNumber(totalBoxes)} dus • $totalPallets palet utuh • ${widget.items.length} produk',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.abuTinta,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.abuTinta,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            if (widget.items.length > 3)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau kode produk...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF94A3B8),
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.abuTinta,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              size: 18,
                              color: AppColors.abuTinta,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
              ),
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Tidak ada produk yang cocok dengan pencarian.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.abuTinta,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return _buildStockItem(item);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStockItem(StockSummary item) {
    return InkWell(
      onTap: () => _showItemDetail(item),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: item.isLowStock
                ? AppColors.kuningMarka
                : const Color(0xFFE2E8F0),
            width: item.isLowStock ? 1.4 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            ProductThumbnail(
              imageUrl: widget.productImages[item.productId],
              productName: item.name,
              width: 58,
              height: 58,
              borderRadius: 12,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.code,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.merahSosro,
                          ),
                        ),
                      ),
                      if (item.isLowStock) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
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
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.tinta,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.fullPallets} palet + ${item.looseRows} baris + ${item.looseBoxes} dus lepas',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${NumberFormatter.formatNumber(item.stockBoxes)} Dus',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: item.isLowStock
                        ? AppColors.teksPeringatan
                        : AppColors.merahSosro,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '≈ ${NumberFormatter.formatDecimal(_palletEquivalent(item))} palet',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.abuTinta,
                  ),
                ),
                const SizedBox(height: 2),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
