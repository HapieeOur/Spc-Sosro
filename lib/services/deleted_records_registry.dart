import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spc_sosro/services/supabase_service.dart';

/// Registri sinkronisasi ID data yang telah dihapus oleh Admin.
///
/// Menyimpan daftar ID terhapus ke `app_settings` melalui RPC `SECURITY DEFINER`
/// `admin_update_settings` (serta cache lokal `SharedPreferences`) sehingga
/// penghapusan transaksi, produk, dan akun tetap bekerja secara global meskipun
/// fungsi RPC hard-delete belum di-deploy di PostgreSQL atau tabel memblokir
/// `DELETE` langsung (`42501: permission denied`).
class DeletedRecordsRegistry {
  DeletedRecordsRegistry._();

  static final DeletedRecordsRegistry instance = DeletedRecordsRegistry._();

  static const String deletedTransactionsKey = 'deleted_transaction_ids';
  static const String deletedProductsKey = 'deleted_product_ids';
  static const String deletedUsersKey = 'deleted_user_ids';

  /// Menentukan apakah error dari percobaan hard-delete boleh dilanjutkan ke
  /// jalur soft-delete aman (`void_stock_transaction` / nonaktif + registri).
  /// Error otorisasi (`SPC02`, `SPC04`, akses ditolak) harus selalu diteruskan.
  static bool shouldUseSoftDeleteFallback(Object error) {
    final msg = error.toString().toLowerCase();
    if (msg.contains('spc02') ||
        msg.contains('spc04') ||
        msg.contains('akses ditolak') ||
        msg.contains('tidak dapat menghapus akun yang sedang digunakan')) {
      return false;
    }

    return msg.contains('pgrst202') ||
        msg.contains('could not find the function') ||
        msg.contains('42501') ||
        msg.contains('permission denied') ||
        msg.contains('23503') ||
        msg.contains('foreign key') ||
        msg.contains('42883') ||
        msg.contains('does not exist');
  }

  /// Mengonversi nilai mentah (JSON string, List, atau null) menjadi `Set<String>`.
  static Set<String> parseIdSet(dynamic raw) {
    if (raw == null) return <String>{};

    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return <String>{};
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Iterable) {
          return _normalizeIterable(decoded);
        }
      } catch (_) {}
      return <String>{};
    }

    if (raw is Iterable) {
      return _normalizeIterable(raw);
    }

    return <String>{};
  }

  static Set<String> _normalizeIterable(Iterable<dynamic> items) {
    final result = <String>{};
    for (final item in items) {
      final str = item?.toString().trim() ?? '';
      if (str.isNotEmpty) {
        result.add(str);
      }
    }
    return result;
  }

  /// Menyaring daftar item agar entri yang ID-nya ada di [deletedIds] tidak tampil.
  static List<T> filterOutDeleted<T>(
    List<T> items,
    Set<String> deletedIds,
    String Function(T item) idOf,
  ) {
    if (deletedIds.isEmpty) return items;
    return items.where((item) => !deletedIds.contains(idOf(item))).toList();
  }

  Future<Set<String>> _loadIds(String key) async {
    final merged = <String>{};

    try {
      final prefs = await SharedPreferences.getInstance();
      merged.addAll(parseIdSet(prefs.getString(key)));
    } catch (_) {}

    try {
      final response = await SupabaseService.client
          .from('app_settings')
          .select('value')
          .eq('key', key)
          .maybeSingle();

      if (response != null && response['value'] != null) {
        merged.addAll(parseIdSet(response['value']));
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(key, jsonEncode(merged.toList()));
        } catch (_) {}
      }
    } catch (_) {}

    return merged;
  }

  Future<void> _markDeleted(String key, String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return;

    final current = await _loadIds(key);
    current.add(cleanId);
    final nextList = current.toList();

    await SupabaseService.client.rpc(
      'admin_update_settings',
      params: {'p_key': key, 'p_value': nextList},
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(nextList));
    } catch (_) {}
  }

  Future<void> _unmarkDeleted(String key, String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return;

    final current = await _loadIds(key);
    if (!current.remove(cleanId)) return;
    final nextList = current.toList();

    try {
      await SupabaseService.client.rpc(
        'admin_update_settings',
        params: {'p_key': key, 'p_value': nextList},
      );
    } catch (_) {}

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(nextList));
    } catch (_) {}
  }

  Future<Set<String>> getDeletedTransactionIds() =>
      _loadIds(deletedTransactionsKey);

  Future<Set<String>> getDeletedProductIds() => _loadIds(deletedProductsKey);

  Future<Set<String>> getDeletedUserIds() => _loadIds(deletedUsersKey);

  Future<void> markTransactionDeleted(String transactionId) =>
      _markDeleted(deletedTransactionsKey, transactionId);

  Future<void> markProductDeleted(String productId) =>
      _markDeleted(deletedProductsKey, productId);

  Future<void> markUserDeleted(String userId) =>
      _markDeleted(deletedUsersKey, userId);

  Future<void> unmarkUserDeleted(String userId) =>
      _unmarkDeleted(deletedUsersKey, userId);
}
