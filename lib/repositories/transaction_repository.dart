import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/errors/error_mapper.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/models/transaction_correction.dart';
import 'package:spc_sosro/services/supabase_service.dart';

class TransactionRepository {
  Future<Map<String, dynamic>> createTransaction({
    required TransactionType type,
    String? note,
    required String clientRequestId,
    required List<Map<String, dynamic>> items,
    DateTime? transactionDate,
  }) async {
    try {
      final response = await SupabaseService.client.rpc(
        'create_stock_transaction',
        params: {
          'p_type': type.value,
          'p_note': note,
          'p_client_request_id': clientRequestId,
          'p_items': items,
        },
      );
      final result = Map<String, dynamic>.from(response as Map);

      // Update custom transaction date jika diinput oleh user
      if (transactionDate != null) {
        final trxId = result['id'] ?? result['transaction_id'];
        final dateStr = transactionDate.toIso8601String().split('T').first;
        if (trxId != null) {
          try {
            await SupabaseService.client
                .from('stock_transactions')
                .update({'transaction_date': dateStr})
                .eq('id', trxId);
            result['transaction_date'] = dateStr;
          } catch (_) {}
        }
      }

      return result;
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<Map<String, dynamic>> voidTransaction({
    required String transactionId,
    required String reason,
  }) async {
    try {
      final response = await SupabaseService.client.rpc(
        'void_stock_transaction',
        params: {'p_transaction_id': transactionId, 'p_reason': reason},
      );
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  /// Menghapus riwayat transaksi secara permanen.
  /// Stok akan otomatis dihitung ulang tanpa transaksi ini.
  Future<void> deleteTransaction(String transactionId) async {
    try {
      try {
        await SupabaseService.client.rpc(
          'admin_delete_transaction',
          params: {'p_transaction_id': transactionId},
        );
        return;
      } catch (_) {
        // RPC belum tersedia -> fallback hapus relasi lalu header transaksi.
      }

      try {
        await SupabaseService.client
            .from('transaction_corrections')
            .delete()
            .eq('original_transaction_id', transactionId);
      } catch (_) {}

      try {
        await SupabaseService.client
            .from('transaction_corrections')
            .delete()
            .eq('corrected_transaction_id', transactionId);
      } catch (_) {}

      try {
        await SupabaseService.client
            .from('stock_transaction_details')
            .delete()
            .eq('transaction_id', transactionId);
      } catch (_) {}

      try {
        await SupabaseService.client
            .from('stock_transactions')
            .update({'correction_of_id': null})
            .eq('correction_of_id', transactionId);
      } catch (_) {}

      await SupabaseService.client
          .from('stock_transactions')
          .delete()
          .eq('id', transactionId);
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<Map<String, dynamic>> correctTransaction({
    required String transactionId,
    required String reason,
    String? note,
    required String clientRequestId,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      final response = await SupabaseService.client.rpc(
        'correct_stock_transaction',
        params: {
          'p_transaction_id': transactionId,
          'p_reason': reason,
          'p_note': note,
          'p_client_request_id': clientRequestId,
          'p_items': items,
        },
      );
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<List<StockTransaction>> fetchTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    TransactionStatus? status,
    String? operatorId,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      var query = SupabaseService.client
          .from('stock_transactions')
          .select('*, stock_transaction_details(*)');

      if (startDate != null) {
        query = query.gte(
          'transaction_date',
          startDate.toIso8601String().split('T').first,
        );
      }
      if (endDate != null) {
        query = query.lte(
          'transaction_date',
          endDate.toIso8601String().split('T').first,
        );
      }
      if (type != null) {
        query = query.eq('transaction_type', type.value);
      }
      if (status != null) {
        query = query.eq('status', status.name);
      }
      if (operatorId != null) {
        query = query.eq('operator_id', operatorId);
      }

      final response = await query
          .order('transaction_date', ascending: false)
          .range(offset, offset + limit - 1);

      return (response as List)
          .map(
            (json) => StockTransaction.fromJson(json as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  /// Mengambil riwayat transaksi yang memuat produk tertentu.
  Future<List<StockTransaction>> fetchTransactionsByProduct(
    String productId, {
    int limit = 100,
  }) async {
    try {
      final response = await SupabaseService.client
          .from('stock_transactions')
          .select('*, stock_transaction_details!inner(*)')
          .eq('stock_transaction_details.product_id', productId)
          .order('transaction_date', ascending: false)
          .limit(limit);

      return (response as List)
          .map(
            (json) => StockTransaction.fromJson(json as Map<String, dynamic>),
          )
          .toList();
    } catch (_) {
      // Fallback: ambil transaksi terbaru lalu saring berdasarkan detail produk.
      try {
        final transactions = await fetchTransactions(limit: 200);
        return transactions
            .where(
              (tx) => tx.details.any((detail) => detail.productId == productId),
            )
            .toList();
      } catch (e) {
        throw ErrorMapper.mapSupabaseError(e);
      }
    }
  }

  Future<StockTransaction> fetchTransactionById(String id) async {
    try {
      final response = await SupabaseService.client
          .from('stock_transactions')
          .select('*, stock_transaction_details(*)')
          .eq('id', id)
          .single();

      return StockTransaction.fromJson(response);
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<List<TransactionCorrection>> fetchCorrections() async {
    try {
      final response = await SupabaseService.client
          .from('transaction_corrections')
          .select()
          .order('corrected_at', ascending: false);

      return (response as List)
          .map(
            (json) =>
                TransactionCorrection.fromJson(json as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }
}
