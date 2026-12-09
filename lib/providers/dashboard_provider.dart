import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spc_sosro/core/utils/block_stock_calculator.dart';
import 'package:spc_sosro/models/dashboard_data.dart';
import 'package:spc_sosro/models/stock_summary.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/models/warehouse_location.dart';
import 'package:spc_sosro/providers/pallet_provider.dart';
import 'package:spc_sosro/providers/transaction_form_provider.dart';
import 'package:spc_sosro/repositories/stock_repository.dart';

final stockRepositoryProvider = Provider<StockRepository>((ref) {
  return StockRepository();
});

final dashboardProvider = FutureProvider.autoDispose<DashboardData>((ref) async {
  final repo = ref.watch(stockRepositoryProvider);
  return repo.getDashboardSummary();
});

final stockSummaryProvider = FutureProvider.autoDispose<List<StockSummary>>((ref) async {
  final repo = ref.watch(stockRepositoryProvider);
  return repo.getStockSummary();
});

final adminMonthlyTrendProvider = FutureProvider.autoDispose<List<MonthTrend>>((ref) async {
  final repo = ref.watch(stockRepositoryProvider);
  return repo.getMonthlyTrends(months: 6);
});

/// Memuat rincian stok per Blok / Rak / Palet untuk 1 produk secara paralel.
Future<List<BlockStockBreakdown>> loadProductBlockBreakdown(
  WidgetRef ref,
  StockSummary item,
) async {
  final txRepo = ref.read(transactionRepositoryProvider);
  final txFuture = txRepo.fetchTransactionsByProduct(
    item.productId,
    limit: 500,
  );
  final locationsFuture = ref
      .read(combinedWarehouseLocationsProvider.future)
      .catchError((_) => <WarehouseLocation>[]);

  final results = await Future.wait<Object>([txFuture, locationsFuture]);
  final transactions = results[0] as List<StockTransaction>;
  final masterLocations = results[1] as List<WarehouseLocation>;

  return calculateProductBlockBreakdown(
    productId: item.productId,
    transactions: transactions,
    masterLocations: masterLocations,
  );
}
