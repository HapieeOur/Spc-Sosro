import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/models/warehouse_location.dart';

/// Filter transaksi berdasarkan query teks (no transaksi, catatan, operator, produk) dan status opsional.
List<StockTransaction> filterTransactions(
  List<StockTransaction> transactions, {
  String searchQuery = '',
  TransactionStatus? status,
}) {
  final q = searchQuery.trim().toLowerCase();

  return transactions.where((tx) {
    if (status != null && tx.status != status) {
      return false;
    }
    if (q.isEmpty) {
      return true;
    }

    final matchNo = tx.transactionNo.toLowerCase().contains(q);
    final matchNote = tx.note?.toLowerCase().contains(q) ?? false;
    final matchOperator = tx.operatorNameSnapshot.toLowerCase().contains(q);
    final matchProduct = tx.details.any(
      (d) =>
          d.productNameSnapshot.toLowerCase().contains(q) ||
          d.productCodeSnapshot.toLowerCase().contains(q),
    );
    return matchNo || matchNote || matchOperator || matchProduct;
  }).toList();
}

/// Filter daftar lokasi/palet pada pencarian Scan QR dan pemilih lokasi.
List<WarehouseLocation> filterLocations(
  List<WarehouseLocation> locations,
  String searchQuery,
) {
  final q = searchQuery.trim().toLowerCase();
  if (q.isEmpty) {
    return locations;
  }

  return locations.where((loc) {
    return loc.block.toLowerCase().contains(q) ||
        loc.rack.toLowerCase().contains(q) ||
        loc.code.toLowerCase().contains(q) ||
        loc.displayName.toLowerCase().contains(q) ||
        (loc.description?.toLowerCase().contains(q) ?? false);
  }).toList();
}
