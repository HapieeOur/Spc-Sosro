import 'package:flutter/material.dart';
import 'package:spc_sosro/core/theme/app_colors.dart';
import 'package:spc_sosro/core/utils/block_stock_calculator.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/core/utils/quantity_calculator.dart';
import 'package:spc_sosro/models/stock_summary.dart';
import 'package:spc_sosro/widgets/product_thumbnail.dart';

enum _BlockFilterMode { all, inStock, empty }

/// Panel "kotak panjang" berisi rincian stok fisik per produk, serta
/// rincian persebaran stok per Blok / Rak / Palet ketika dibuka untuk 1 produk.
class StockDetailSheet extends StatefulWidget {
  final List<StockSummary> items;
  final Map<String, String?> productImages;
  final String title;
  final String? subtitle;
  final Future<List<BlockStockBreakdown>> Function(StockSummary item)?
      loadBlockBreakdown;
  final List<BlockStockBreakdown>? initialBlockBreakdowns;

  const StockDetailSheet({
    super.key,
    required this.items,
    required this.productImages,
    this.title = 'Stok Fisik Gudang',
    this.subtitle,
    this.loadBlockBreakdown,
    this.initialBlockBreakdowns,
  });

  static Future<void> show(
    BuildContext context, {
    required List<StockSummary> items,
    required Map<String, String?> productImages,
    String title = 'Stok Fisik Gudang',
    String? subtitle,
    Future<List<BlockStockBreakdown>> Function(StockSummary item)?
        loadBlockBreakdown,
    List<BlockStockBreakdown>? initialBlockBreakdowns,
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
        loadBlockBreakdown: loadBlockBreakdown,
        initialBlockBreakdowns: initialBlockBreakdowns,
      ),
    );
  }

  @override
  State<StockDetailSheet> createState() => _StockDetailSheetState();
}

class _StockDetailSheetState extends State<StockDetailSheet> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _blockSearchController = TextEditingController();
  String _searchQuery = '';
  String _blockSearchQuery = '';
  _BlockFilterMode _blockFilterMode = _BlockFilterMode.all;

  List<BlockStockBreakdown>? _blockBreakdowns;
  bool _isLoadingBlocks = false;
  String? _blockLoadError;

  bool get _hasSingleProductBlockView =>
      widget.items.length == 1 &&
      (widget.loadBlockBreakdown != null ||
          widget.initialBlockBreakdowns != null);

  @override
  void initState() {
    super.initState();
    if (widget.initialBlockBreakdowns != null) {
      _blockBreakdowns = widget.initialBlockBreakdowns;
    } else if (widget.items.length == 1 && widget.loadBlockBreakdown != null) {
      _fetchBlockBreakdowns(widget.items.first);
    }
  }

  Future<void> _fetchBlockBreakdowns(StockSummary item) async {
    setState(() {
      _isLoadingBlocks = true;
      _blockLoadError = null;
    });
    try {
      final result = await widget.loadBlockBreakdown!(item);
      if (!mounted) return;
      setState(() {
        _blockBreakdowns = result;
        _isLoadingBlocks = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _blockLoadError = 'Gagal memuat rincian blok: $e';
        _isLoadingBlocks = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _blockSearchController.dispose();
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

  List<BlockStockBreakdown> get _filteredBlocks {
    final all = _blockBreakdowns ?? const <BlockStockBreakdown>[];
    final byMode = switch (_blockFilterMode) {
      _BlockFilterMode.all => all,
      _BlockFilterMode.inStock => all.where((b) => b.netBoxes > 0).toList(),
      _BlockFilterMode.empty => all.where((b) => b.netBoxes <= 0).toList(),
    };
    return filterBlockBreakdowns(byMode, _blockSearchQuery);
  }

  double _palletEquivalent(StockSummary item) {
    if (item.boxesPerPallet <= 0) return 0;
    return item.stockBoxes / item.boxesPerPallet;
  }

  void _onStockCardTap(StockSummary item) {
    if (widget.items.length > 1 && widget.loadBlockBreakdown != null) {
      StockDetailSheet.show(
        context,
        items: [item],
        productImages: {item.productId: widget.productImages[item.productId]},
        title: item.name,
        subtitle:
            '${NumberFormatter.formatNumber(item.stockBoxes)} dus • ${item.fullPallets} palet utuh',
        loadBlockBreakdown: widget.loadBlockBreakdown,
      );
      return;
    }
    _showItemDetail(item);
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
            if (_hasSingleProductBlockView)
              Expanded(child: _buildSingleProductWithBlocks(widget.items.first))
            else
              Expanded(child: _buildMultiProductList()),
          ],
        ),
      ),
    );
  }

  Widget _buildSingleProductWithBlocks(StockSummary product) {
    final allBlocks = _blockBreakdowns ?? const <BlockStockBreakdown>[];
    final inStockCount = allBlocks.where((b) => b.netBoxes > 0).length;
    final emptyCount = allBlocks.where((b) => b.netBoxes <= 0).length;
    final filteredBlocks = _filteredBlocks;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: _buildStockItem(product),
        ),
        const Divider(height: 1, color: Color(0xFFF1F5F9)),
        // Area Rincian Blok + Search + Filter Chips
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Rincian Stok per Blok & Lokasi',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.tinta,
                      ),
                    ),
                  ),
                  if (!_isLoadingBlocks && _blockLoadError == null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.merahMuda,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$inStockCount terisi / ${allBlocks.length} blok',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.merahSosro,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _blockSearchController,
                decoration: InputDecoration(
                  hintText: 'Cari blok, rak, atau kode (misal: Blok A, A-01, Loading)...',
                  hintStyle: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF94A3B8),
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: AppColors.abuTinta,
                  ),
                  suffixIcon: _blockSearchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            size: 18,
                            color: AppColors.abuTinta,
                          ),
                          onPressed: () {
                            _blockSearchController.clear();
                            setState(() => _blockSearchQuery = '');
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
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: AppColors.merahSosro,
                      width: 1.4,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onChanged: (value) => setState(() => _blockSearchQuery = value),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildBlockFilterChip(
                      label: 'Semua (${allBlocks.length})',
                      selected: _blockFilterMode == _BlockFilterMode.all,
                      onTap: () =>
                          setState(() => _blockFilterMode = _BlockFilterMode.all),
                    ),
                    const SizedBox(width: 8),
                    _buildBlockFilterChip(
                      label: 'Ada Stok ($inStockCount)',
                      selected: _blockFilterMode == _BlockFilterMode.inStock,
                      onTap: () => setState(
                        () => _blockFilterMode = _BlockFilterMode.inStock,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildBlockFilterChip(
                      label: 'Habis / Kosong ($emptyCount)',
                      selected: _blockFilterMode == _BlockFilterMode.empty,
                      onTap: () => setState(
                        () => _blockFilterMode = _BlockFilterMode.empty,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFF1F5F9)),
        Expanded(
          child: _isLoadingBlocks
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppColors.merahSosro),
                      SizedBox(height: 10),
                      Text(
                        'Menghitung stok tiap blok...',
                        style: TextStyle(fontSize: 12, color: AppColors.abuTinta),
                      ),
                    ],
                  ),
                )
              : _blockLoadError != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: AppColors.bata,
                              size: 32,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _blockLoadError!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.abuTinta,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: () => _fetchBlockBreakdowns(product),
                              child: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : filteredBlocks.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _blockSearchQuery.trim().isNotEmpty
                                  ? 'Tidak ada blok yang cocok dengan "$_blockSearchQuery".'
                                  : 'Belum ada data blok atau lokasi yang sesuai filter.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.abuTinta,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                          itemCount: filteredBlocks.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            return _buildBlockBreakdownCard(
                              product,
                              filteredBlocks[index],
                            );
                          },
                        ),
        ),
      ],
    );
  }

  Widget _buildBlockFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.merahSosro : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.merahSosro : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.abuTinta,
          ),
        ),
      ),
    );
  }

  Widget _buildBlockBreakdownCard(
    StockSummary product,
    BlockStockBreakdown block,
  ) {
    final hasStock = block.netBoxes > 0;
    final isDepleted = block.isDepleted;
    final displayUnits = hasStock &&
            product.rowsPerPallet > 0 &&
            product.boxesPerRow > 0
        ? QuantityCalculator.convertBoxesToDisplay(
            totalBoxes: block.netBoxes,
            rowsPerPallet: product.rowsPerPallet,
            boxesPerRow: product.boxesPerRow,
          )
        : null;

    final Color accentColor = hasStock
        ? AppColors.merahSosro
        : isDepleted
            ? AppColors.teksPeringatan
            : const Color(0xFF94A3B8);
    final Color iconBg = hasStock
        ? AppColors.merahMuda
        : isDepleted
            ? AppColors.kuningMarkaMuda
            : const Color(0xFFF1F5F9);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasStock
              ? AppColors.merahSosro.withValues(alpha: 0.25)
              : isDepleted
                  ? AppColors.kuningMarka.withValues(alpha: 0.45)
                  : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              block.hasLocation
                  ? Icons.grid_view_rounded
                  : Icons.help_outline_rounded,
              size: 18,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      block.label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.tinta,
                      ),
                    ),
                    if (block.code != null && block.code!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          block.code!,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.merahSosro,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                if (block.isUntouched)
                  const Text(
                    'Belum ada barang masuk / keluar',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    children: [
                      Text(
                        '+${NumberFormatter.formatNumber(block.inBoxes)} Masuk',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF15803D),
                        ),
                      ),
                      Text(
                        '-${NumberFormatter.formatNumber(block.outBoxes)} Keluar',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.bata,
                        ),
                      ),
                    ],
                  ),
                if (displayUnits != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${displayUnits.pallets} palet + ${displayUnits.rows} baris + ${displayUnits.boxes} dus',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.abuTinta,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${NumberFormatter.formatNumber(block.netBoxes)} Dus',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: hasStock
                      ? AppColors.merahSosro
                      : isDepleted
                          ? AppColors.teksPeringatan
                          : const Color(0xFF94A3B8),
                ),
              ),
              const SizedBox(height: 3),
              if (isDepleted)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.kuningMarkaMuda,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Text(
                    'HABIS',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.teksPeringatan,
                    ),
                  ),
                )
              else if (block.isUntouched)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Text(
                    'KOSONG',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Text(
                    'TERISI',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMultiProductList() {
    final filtered = _filteredItems;

    return Column(
      children: [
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
    );
  }

  Widget _buildStockItem(StockSummary item) {
    return InkWell(
      onTap: () => _onStockCardTap(item),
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
