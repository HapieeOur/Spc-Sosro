import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/errors/error_mapper.dart';
import 'package:spc_sosro/models/dashboard_data.dart';
import 'package:spc_sosro/models/stock_opening_balance.dart';
import 'package:spc_sosro/models/stock_summary.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/services/deleted_records_registry.dart';
import 'package:spc_sosro/services/supabase_service.dart';

class StockRepository {
  /// Mengagregasi data transaksi menjadi ringkasan bulanan selama [monthCount] bulan terakhir.
  /// Transaksi berstatus voided dikecualikan dan bulan tanpa transaksi bernilai 0.
  static List<MonthTrend> aggregateMonthlyTrends(
    List<StockTransaction> transactions, {
    DateTime? now,
    int monthCount = 6,
  }) {
    final refNow = now ?? DateTime.now();
    final buckets = <String, ({int inBoxes, int outBoxes})>{};

    for (final tx in transactions) {
      if (tx.status == TransactionStatus.voided) continue;
      final key = '${tx.transactionDate.year}-${tx.transactionDate.month}';
      final prev = buckets[key] ?? (inBoxes: 0, outBoxes: 0);
      if (tx.transactionType == TransactionType.stockIn) {
        buckets[key] = (inBoxes: prev.inBoxes + tx.totalBoxes, outBoxes: prev.outBoxes);
      } else {
        buckets[key] = (inBoxes: prev.inBoxes, outBoxes: prev.outBoxes + tx.totalBoxes);
      }
    }

    final result = <MonthTrend>[];
    for (int i = monthCount - 1; i >= 0; i--) {
      final monthStart = DateTime(refNow.year, refNow.month - i, 1);
      final key = '${monthStart.year}-${monthStart.month}';
      final sums = buckets[key] ?? (inBoxes: 0, outBoxes: 0);
      result.add(
        MonthTrend(
          year: monthStart.year,
          month: monthStart.month,
          inBoxes: sums.inBoxes,
          outBoxes: sums.outBoxes,
        ),
      );
    }
    return result;
  }

  Future<List<MonthTrend>> getMonthlyTrends({int months = 6}) async {
    try {
      final now = DateTime.now();
      final startDate = DateTime(now.year, now.month - (months - 1), 1);
      final startStr = startDate.toIso8601String().split('T').first;

      final response = await SupabaseService.client
          .from('stock_transactions')
          .select()
          .gte('transaction_date', startStr)
          .neq('status', 'voided')
          .order('transaction_date', ascending: true);

      final deletedTxIds =
          await DeletedRecordsRegistry.instance.getDeletedTransactionIds();

      final transactions = DeletedRecordsRegistry.filterOutDeleted(
        (response as List)
            .map(
              (json) => StockTransaction.fromJson(json as Map<String, dynamic>),
            )
            .toList(),
        deletedTxIds,
        (tx) => tx.id,
      );

      return aggregateMonthlyTrends(transactions, now: now, monthCount: months);
    } catch (_) {
      return aggregateMonthlyTrends(const [], monthCount: months);
    }
  }

  Future<List<StockSummary>> getStockSummary({DateTime? asOfDate}) async {
    try {
      final response = await SupabaseService.client.rpc(
        'get_stock_summary',
        params: {
          if (asOfDate != null)
            'p_as_of_date': asOfDate.toIso8601String().split('T').first,
        },
      );

      final deletedProductIds =
          await DeletedRecordsRegistry.instance.getDeletedProductIds();

      final list = (response as List)
          .map((json) => StockSummary.fromJson(json as Map<String, dynamic>))
          .toList();

      return DeletedRecordsRegistry.filterOutDeleted(
        list,
        deletedProductIds,
        (s) => s.productId,
      );
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<List<Map<String, dynamic>>> getDailyStockReport({
    required DateTime startDate,
    required DateTime endDate,
    String? productId,
  }) async {
    try {
      final response = await SupabaseService.client.rpc(
        'get_daily_stock_report',
        params: {
          'p_start_date': startDate.toIso8601String().split('T').first,
          'p_end_date': endDate.toIso8601String().split('T').first,
          'p_product_id': ?productId,
        },
      );

      return (response as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<DashboardData> getDashboardSummary() async {
    try {
      final response = await SupabaseService.client.rpc('get_dashboard_summary');
      final raw = DashboardData.fromJson(Map<String, dynamic>.from(response as Map));
      final deletedProductIds =
          await DeletedRecordsRegistry.instance.getDeletedProductIds();
      if (deletedProductIds.isEmpty) return raw;

      return DashboardData(
        todayInBoxes: raw.todayInBoxes,
        todayOutBoxes: raw.todayOutBoxes,
        todayInPalletEquivalent: raw.todayInPalletEquivalent,
        todayOutPalletEquivalent: raw.todayOutPalletEquivalent,
        stockByProduct: DeletedRecordsRegistry.filterOutDeleted(
          raw.stockByProduct,
          deletedProductIds,
          (s) => s.productId,
        ),
        lowStock: DeletedRecordsRegistry.filterOutDeleted(
          raw.lowStock,
          deletedProductIds,
          (s) => s.productId,
        ),
        recentActivity: raw.recentActivity,
        sevenDayTrend: raw.sevenDayTrend,
      );
    } catch (e) {
      // Fallback anggun jika RPC get_dashboard_summary di PostgreSQL belum diperbarui
      try {
        final stockList = await getStockSummary();
        final lowStock = stockList.where((p) => p.isLowStock).toList();
        return DashboardData(
          todayInBoxes: 0,
          todayOutBoxes: 0,
          todayInPalletEquivalent: 0.0,
          todayOutPalletEquivalent: 0.0,
          stockByProduct: stockList,
          lowStock: lowStock,
          recentActivity: [],
          sevenDayTrend: [],
        );
      } catch (_) {
        throw ErrorMapper.mapSupabaseError(e);
      }
    }
  }

  Future<void> adminSetOpeningBalance({
    required String productId,
    required int qtyBoxes,
    required DateTime effectiveDate,
    required String note,
  }) async {
    try {
      await SupabaseService.client.rpc(
        'admin_set_opening_balance',
        params: {
          'p_product_id': productId,
          'p_qty_boxes': qtyBoxes,
          'p_effective_date': effectiveDate.toIso8601String().split('T').first,
          'p_note': note,
        },
      );
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<List<StockOpeningBalance>> fetchOpeningBalances() async {
    try {
      final response = await SupabaseService.client
          .from('stock_opening_balances')
          .select()
          .order('effective_date', ascending: false);

      return (response as List)
          .map((json) => StockOpeningBalance.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }
}
