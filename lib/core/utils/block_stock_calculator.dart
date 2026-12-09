import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/utils/transaction_location_parser.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/models/warehouse_location.dart';

/// Ringkasan stok dan mutasi suatu produk pada satu Blok / Rak / Palet tertentu.
class BlockStockBreakdown {
  final String key;
  final String label;
  final String? code;
  final String? description;
  final int inBoxes;
  final int outBoxes;
  final int netBoxes;
  final bool isFromMaster;
  final bool hasLocation;

  const BlockStockBreakdown({
    required this.key,
    required this.label,
    this.code,
    this.description,
    required this.inBoxes,
    required this.outBoxes,
    required this.netBoxes,
    required this.isFromMaster,
    required this.hasLocation,
  });

  /// True jika blok ini pernah terisi / mengalami mutasi, namun saat ini stoknya habis (<= 0).
  bool get isDepleted => (inBoxes > 0 || outBoxes > 0) && netBoxes <= 0;

  /// True jika blok ini belum pernah mencatat transaksi sama sekali.
  bool get isUntouched => inBoxes == 0 && outBoxes == 0 && netBoxes == 0;
}

class _MutableBlockBucket {
  final String key;
  String label;
  String? code;
  String? description;
  int inBoxes = 0;
  int outBoxes = 0;
  bool isFromMaster;
  final bool hasLocation;

  _MutableBlockBucket({
    required this.key,
    required this.label,
    this.code,
    this.description,
    required this.isFromMaster,
    required this.hasLocation,
  });

  BlockStockBreakdown toImmutable() {
    return BlockStockBreakdown(
      key: key,
      label: label,
      code: code,
      description: description,
      inBoxes: inBoxes,
      outBoxes: outBoxes,
      netBoxes: inBoxes - outBoxes,
      isFromMaster: isFromMaster,
      hasLocation: hasLocation,
    );
  }
}

/// Menghitung rincian stok per Blok / Rak / Palet untuk [productId] berdasarkan
/// daftar master lokasi ([masterLocations]) dan riwayat transaksi ([transactions]).
///
/// Hanya transaksi berstatus `posted` yang dihitung.
/// Semua lokasi yang ditambahkan Admin akan selalu muncul agar Admin tahu mana
/// yang terisi, mana yang bertambah, dan mana yang habis/kosong.
List<BlockStockBreakdown> calculateProductBlockBreakdown({
  required String productId,
  required List<StockTransaction> transactions,
  List<WarehouseLocation> masterLocations = const [],
}) {
  const unassignedKey = '__UNASSIGNED__';
  final buckets = <String, _MutableBlockBucket>{};
  final labelToKey = <String, String>{};

  // 1. Seed seluruh master lokasi & palet yang dibuat Admin
  for (final loc in masterLocations) {
    final cleanCode = loc.code.trim();
    final cleanLabel = loc.displayName.trim();
    final key = (cleanCode.isNotEmpty ? cleanCode : cleanLabel).toUpperCase();
    if (key.isEmpty || buckets.containsKey(key)) continue;

    buckets[key] = _MutableBlockBucket(
      key: key,
      label: cleanLabel.isNotEmpty ? cleanLabel : cleanCode,
      code: cleanCode.isNotEmpty ? cleanCode : null,
      description: loc.description?.trim().isNotEmpty == true
          ? loc.description!.trim()
          : null,
      isFromMaster: true,
      hasLocation: true,
    );
    if (cleanLabel.isNotEmpty) {
      labelToKey[cleanLabel.toUpperCase()] = key;
    }
  }

  // 2. Agregasi mutasi transaksi posted untuk productId ini
  for (final tx in transactions) {
    if (tx.status != TransactionStatus.posted) continue;

    final productBoxes = tx.details
        .where((d) => d.productId == productId)
        .fold<int>(0, (sum, d) => sum + d.totalBoxes);
    if (productBoxes <= 0) continue;

    final locInfo = TransactionLocationInfo.parse(tx.note);
    _MutableBlockBucket bucket;

    if (!locInfo.hasLocation) {
      bucket = buckets.putIfAbsent(
        unassignedKey,
        () => _MutableBlockBucket(
          key: unassignedKey,
          label: 'Tanpa Lokasi / Blok Lama',
          code: null,
          description: 'Transaksi lama yang belum memilih blok/rak',
          isFromMaster: false,
          hasLocation: false,
        ),
      );
    } else {
      final rawCode = locInfo.code?.trim() ?? '';
      final rawLabel = locInfo.blockLabel?.trim() ?? '';
      final codeKey = rawCode.toUpperCase();
      final labelKey = rawLabel.toUpperCase();

      String? matchedKey;
      if (codeKey.isNotEmpty && buckets.containsKey(codeKey)) {
        matchedKey = codeKey;
      } else if (labelKey.isNotEmpty && labelToKey.containsKey(labelKey)) {
        matchedKey = labelToKey[labelKey];
      } else if (labelKey.isNotEmpty && buckets.containsKey(labelKey)) {
        matchedKey = labelKey;
      }

      final targetKey = matchedKey ??
          (codeKey.isNotEmpty ? codeKey : labelKey);

      bucket = buckets.putIfAbsent(
        targetKey,
        () => _MutableBlockBucket(
          key: targetKey,
          label: rawLabel.isNotEmpty ? rawLabel : rawCode,
          code: rawCode.isNotEmpty ? rawCode : null,
          isFromMaster: false,
          hasLocation: true,
        ),
      );
      if (rawLabel.isNotEmpty && !labelToKey.containsKey(labelKey)) {
        labelToKey[labelKey] = targetKey;
      }
    }

    if (tx.transactionType == TransactionType.stockIn) {
      bucket.inBoxes += productBoxes;
    } else {
      bucket.outBoxes += productBoxes;
    }
  }

  final results = buckets.values
      .map((b) => b.toImmutable())
      // Jangan tampilkan bucket unassigned jika tidak punya mutasi sama sekali
      .where((b) => b.hasLocation || b.inBoxes > 0 || b.outBoxes > 0)
      .toList();

  // 3. Urutkan:
  //    - Lokasi valid dengan stok > 0 dulu (terbesar di atas)
  //    - Lokasi valid yang habis setelah ada mutasi
  //    - Lokasi master kosong lainnya (urut abjad nama & kode)
  //    - Bucket 'Tanpa Lokasi' di paling bawah
  results.sort((a, b) {
    if (a.hasLocation != b.hasLocation) {
      return a.hasLocation ? -1 : 1;
    }
    final aHasStock = a.netBoxes > 0;
    final bHasStock = b.netBoxes > 0;
    if (aHasStock != bHasStock) {
      return aHasStock ? -1 : 1;
    }
    if (aHasStock && bHasStock && a.netBoxes != b.netBoxes) {
      return b.netBoxes.compareTo(a.netBoxes);
    }
    final aTouched = !a.isUntouched;
    final bTouched = !b.isUntouched;
    if (aTouched != bTouched) {
      return aTouched ? -1 : 1;
    }
    final labelCmp = a.label.toLowerCase().compareTo(b.label.toLowerCase());
    if (labelCmp != 0) return labelCmp;
    return (a.code ?? '').toLowerCase().compareTo((b.code ?? '').toLowerCase());
  });

  return results;
}

/// Filter daftar rincian blok berdasarkan kata kunci (nama blok, rak, kode, deskripsi).
List<BlockStockBreakdown> filterBlockBreakdowns(
  List<BlockStockBreakdown> items,
  String query,
) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return items;
  return items.where((item) {
    return item.label.toLowerCase().contains(q) ||
        (item.code?.toLowerCase().contains(q) ?? false) ||
        (item.description?.toLowerCase().contains(q) ?? false);
  }).toList();
}
