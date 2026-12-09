import 'package:flutter/foundation.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/errors/error_mapper.dart';
import 'package:spc_sosro/models/activity_log.dart';
import 'package:spc_sosro/models/dashboard_data.dart';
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

  /// Menentukan waktu referensi "hari ini" yang tahan terhadap perbedaan jam perangkat vs server Supabase.
  static DateTime resolveReferenceNow({
    DateTime? clientNow,
    int? sessionExpiresAtSeconds,
  }) {
    final localNow = clientNow ?? DateTime.now();
    if (sessionExpiresAtSeconds == null || sessionExpiresAtSeconds <= 0) {
      return localNow;
    }

    final serverEstimateUtc = DateTime.fromMillisecondsSinceEpoch(
      (sessionExpiresAtSeconds - 1800) * 1000,
      isUtc: true,
    );
    if (localNow.toUtc().difference(serverEstimateUtc).abs() >
        const Duration(hours: 12)) {
      final wib = serverEstimateUtc.add(const Duration(hours: 7));
      return DateTime(wib.year, wib.month, wib.day, wib.hour, wib.minute, wib.second);
    }
    return localNow;
  }

  Future<List<MonthTrend>> getMonthlyTrends({int months = 6}) async {
    final refNow = resolveReferenceNow(
      sessionExpiresAtSeconds: SupabaseService.auth.currentSession?.expiresAt,
    );
    try {
      final startDate = DateTime(refNow.year, refNow.month - (months - 1), 1);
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

      return aggregateMonthlyTrends(transactions, now: refNow, monthCount: months);
    } catch (_) {
      return aggregateMonthlyTrends(const [], now: refNow, monthCount: months);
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

  /// Mengagregasi transaksi [posted] untuk ringkasan hari ini dan tren harian.
  static ({
    int todayInBoxes,
    int todayOutBoxes,
    double todayInPalletEquivalent,
    double todayOutPalletEquivalent,
    List<DayTrend> sevenDayTrend,
  }) aggregateDashboardTransactions(
    List<StockTransaction> transactions, {
    DateTime? now,
    int dayCount = 7,
  }) {
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);

    var todayInBoxes = 0;
    var todayOutBoxes = 0;
    var todayInPalletEquivalent = 0.0;
    var todayOutPalletEquivalent = 0.0;
    final buckets = <String, ({int inBoxes, int outBoxes})>{};

    for (final tx in transactions) {
      if (tx.status != TransactionStatus.posted) continue;

      final localDate = tx.transactionDate.isUtc
          ? tx.transactionDate.toLocal()
          : tx.transactionDate;
      final txDay = DateTime(localDate.year, localDate.month, localDate.day);
      final key = '${txDay.year}-${txDay.month}-${txDay.day}';
      final prev = buckets[key] ?? (inBoxes: 0, outBoxes: 0);

      if (tx.transactionType == TransactionType.stockIn) {
        buckets[key] = (
          inBoxes: prev.inBoxes + tx.totalBoxes,
          outBoxes: prev.outBoxes,
        );
        if (txDay == today) {
          todayInBoxes += tx.totalBoxes;
          todayInPalletEquivalent += tx.totalPalletEquivalent;
        }
      } else {
        buckets[key] = (
          inBoxes: prev.inBoxes,
          outBoxes: prev.outBoxes + tx.totalBoxes,
        );
        if (txDay == today) {
          todayOutBoxes += tx.totalBoxes;
          todayOutPalletEquivalent += tx.totalPalletEquivalent;
        }
      }
    }

    final sevenDayTrend = <DayTrend>[];
    for (int i = dayCount - 1; i >= 0; i--) {
      final day = DateTime(today.year, today.month, today.day - i);
      final key = '${day.year}-${day.month}-${day.day}';
      final sums = buckets[key] ?? (inBoxes: 0, outBoxes: 0);
      sevenDayTrend.add(
        DayTrend(
          date: day,
          inBoxes: sums.inBoxes,
          outBoxes: sums.outBoxes,
        ),
      );
    }

    return (
      todayInBoxes: todayInBoxes,
      todayOutBoxes: todayOutBoxes,
      todayInPalletEquivalent: todayInPalletEquivalent,
      todayOutPalletEquivalent: todayOutPalletEquivalent,
      sevenDayTrend: sevenDayTrend,
    );
  }

  Future<DashboardData> getDashboardSummary() async {
    final stockList = await getStockSummary();
    final lowStock = stockList.where((p) => p.isLowStock).toList();

    final refNow = resolveReferenceNow(
      sessionExpiresAtSeconds: SupabaseService.auth.currentSession?.expiresAt,
    );

    List<StockTransaction> transactions = const [];
    try {
      final txResponse = await SupabaseService.client
          .from('stock_transactions')
          .select()
          .eq('status', 'posted')
          .order('created_at', ascending: false)
          .limit(300);

      Set<String> deletedTxIds = <String>{};
      try {
        deletedTxIds =
            await DeletedRecordsRegistry.instance.getDeletedTransactionIds();
      } catch (_) {}

      final parsed = <StockTransaction>[];
      for (final item in txResponse as List) {
        try {
          parsed.add(
            StockTransaction.fromJson(Map<String, dynamic>.from(item as Map)),
          );
        } catch (parseErr) {
          debugPrint('Skip invalid dashboard transaction row: $parseErr');
        }
      }

      transactions = DeletedRecordsRegistry.filterOutDeleted(
        parsed,
        deletedTxIds,
        (tx) => tx.id,
      );
    } catch (e) {
      debugPrint('Dashboard transactions query error: $e');
      transactions = const [];
    }

    final agg = aggregateDashboardTransactions(transactions, now: refNow);

    List<ActivityLog> recentActivity = const [];
    try {
      final logResponse = await SupabaseService.client
          .from('activity_logs')
          .select()
          .order('created_at', ascending: false)
          .limit(10);

      recentActivity = (logResponse as List)
          .map((json) => ActivityLog.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (_) {
      recentActivity = const [];
    }

    return DashboardData(
      todayInBoxes: agg.todayInBoxes,
      todayOutBoxes: agg.todayOutBoxes,
      todayInPalletEquivalent: agg.todayInPalletEquivalent,
      todayOutPalletEquivalent: agg.todayOutPalletEquivalent,
      stockByProduct: stockList,
      lowStock: lowStock,
      recentActivity: recentActivity,
      sevenDayTrend: agg.sevenDayTrend,
    );
  }
}
