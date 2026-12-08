import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spc_sosro/core/errors/error_mapper.dart';
import 'package:spc_sosro/models/product.dart';
import 'package:spc_sosro/services/deleted_records_registry.dart';
import 'package:spc_sosro/services/supabase_service.dart';

class ProductRepository {
  static const _imageSettingsKey = 'product_images';

  /// Mutasi map gambar produk: menyimpan jika [imageUrl] valid, menghapus key [productId]/[code] jika kosong/null.
  static Map<String, String> applyImageMutation(
    Map<String, String> currentMap, {
    String? productId,
    required String code,
    String? imageUrl,
  }) {
    final next = Map<String, String>.from(currentMap);
    final trimmed = imageUrl?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      if (productId != null && productId.isNotEmpty) {
        next[productId] = trimmed;
      }
      next[code] = trimmed;
    } else {
      if (productId != null && productId.isNotEmpty) {
        next.remove(productId);
      }
      next.remove(code);
    }
    return next;
  }

  /// Resolusi foto produk: gunakan `product.imageUrl` jika tidak kosong, atau ambil dari [imageMap].
  static Product resolveImageForProduct(
    Product product,
    Map<String, String> imageMap,
  ) {
    final direct = product.imageUrl?.trim();
    final attachedImage = (direct != null && direct.isNotEmpty)
        ? direct
        : (imageMap[product.id] ?? imageMap[product.code]);
    return product.copyWith(imageUrl: attachedImage);
  }

  Future<Map<String, String>> _loadImageMap() async {
    final map = <String, String>{};

    // 1. Baca dari SharedPreferences lokal terlebih dahulu untuk kecepatan
    try {
      final prefs = await SharedPreferences.getInstance();
      final localJson = prefs.getString(_imageSettingsKey);
      if (localJson != null && localJson.isNotEmpty) {
        final decoded = jsonDecode(localJson) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          map[entry.key] = entry.value.toString();
        }
      }
    } catch (_) {}

    // 2. Baca dari Supabase app_settings
    try {
      final response = await SupabaseService.client
          .from('app_settings')
          .select('value')
          .eq('key', _imageSettingsKey)
          .maybeSingle();

      if (response != null && response['value'] != null) {
        final val = response['value'];
        Map<String, dynamic> remoteMap = {};
        if (val is String) {
          remoteMap = jsonDecode(val) as Map<String, dynamic>;
        } else if (val is Map) {
          remoteMap = val.cast<String, dynamic>();
        }
        for (final entry in remoteMap.entries) {
          map[entry.key] = entry.value.toString();
        }

        // Sinkronisasi ke cache lokal
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_imageSettingsKey, jsonEncode(map));
        } catch (_) {}
      }
    } catch (_) {}

    return map;
  }

  Future<void> _saveImageForProduct({
    String? productId,
    required String code,
    String? imageUrl,
  }) async {
    final currentMap = await _loadImageMap();
    final imageMap = applyImageMutation(
      currentMap,
      productId: productId,
      code: code,
      imageUrl: imageUrl,
    );

    // Simpan ke SharedPreferences
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_imageSettingsKey, jsonEncode(imageMap));
    } catch (_) {}

    // Simpan ke Supabase app_settings
    try {
      await SupabaseService.client.rpc(
        'admin_update_settings',
        params: {'p_key': _imageSettingsKey, 'p_value': imageMap},
      );
    } catch (_) {
      try {
        await SupabaseService.client.from('app_settings').upsert({
          'key': _imageSettingsKey,
          'value': imageMap,
        });
      } catch (_) {}
    }
  }

  Future<List<Product>> fetchActiveProducts() async {
    try {
      final response = await SupabaseService.client
          .from('products')
          .select()
          .eq('is_active', true)
          .order('name');

      final imageMap = await _loadImageMap();
      final deletedIds =
          await DeletedRecordsRegistry.instance.getDeletedProductIds();

      final products = (response as List).map((json) {
        final p = Product.fromJson(json as Map<String, dynamic>);
        return resolveImageForProduct(p, imageMap);
      }).toList();

      return DeletedRecordsRegistry.filterOutDeleted(
        products,
        deletedIds,
        (p) => p.id,
      );
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<List<Product>> fetchAllProducts() async {
    try {
      final response = await SupabaseService.client
          .from('products')
          .select()
          .order('name');

      final imageMap = await _loadImageMap();
      final deletedIds =
          await DeletedRecordsRegistry.instance.getDeletedProductIds();

      final products = (response as List).map((json) {
        final p = Product.fromJson(json as Map<String, dynamic>);
        return resolveImageForProduct(p, imageMap);
      }).toList();

      return DeletedRecordsRegistry.filterOutDeleted(
        products,
        deletedIds,
        (p) => p.id,
      );
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<void> adminSaveProduct({
    String? productId,
    required String code,
    required String name,
    required int rowsPerPallet,
    required int boxesPerRow,
    required int minStockBoxes,
    required bool isActive,
    String? imageUrl,
  }) async {
    try {
      await SupabaseService.client.rpc(
        'admin_save_product',
        params: {
          'p_product_id': productId,
          'p_code': code,
          'p_name': name,
          'p_rows_per_pallet': rowsPerPallet,
          'p_boxes_per_row': boxesPerRow,
          'p_min_stock_boxes': minStockBoxes,
          'p_is_active': isActive,
        },
      );

      final cleanImage = (imageUrl != null && imageUrl.trim().isNotEmpty)
          ? imageUrl.trim()
          : null;
      await _saveImageForProduct(
        productId: productId,
        code: code,
        imageUrl: cleanImage,
      );

      try {
        if (productId != null) {
          await SupabaseService.client
              .from('products')
              .update({'image_url': cleanImage})
              .eq('id', productId);
        } else {
          await SupabaseService.client
              .from('products')
              .update({'image_url': cleanImage})
              .eq('code', code);
        }
      } catch (_) {}
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<void> adminSetProductStatus({
    required String productId,
    required bool isActive,
  }) async {
    try {
      await SupabaseService.client.rpc(
        'admin_set_product_status',
        params: {'p_product_id': productId, 'p_is_active': isActive},
      );
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  /// Menghapus produk dari daftar master.
  /// Mencoba RPC hard-delete terlebih dahulu; jika RPC belum tersedia atau
  /// produk masih terhubung ke riwayat transaksi, produk dinonaktifkan melalui
  /// RPC `admin_set_product_status` lalu disembunyikan secara global via
  /// `DeletedRecordsRegistry`.
  Future<void> adminDeleteProduct({
    required String productId,
    String? code,
  }) async {
    try {
      var hardDeleted = false;
      try {
        await SupabaseService.client.rpc(
          'admin_delete_product',
          params: {'p_product_id': productId},
        );
        hardDeleted = true;
      } catch (e) {
        if (!DeletedRecordsRegistry.shouldUseSoftDeleteFallback(e)) {
          rethrow;
        }
      }

      if (!hardDeleted) {
        await adminSetProductStatus(productId: productId, isActive: false);
        await DeletedRecordsRegistry.instance.markProductDeleted(productId);
      }

      // Bersihkan cache foto produk agar tidak tersisa setelah dihapus.
      if (code != null && code.isNotEmpty) {
        try {
          await _saveImageForProduct(
            productId: productId,
            code: code,
            imageUrl: null,
          );
        } catch (_) {}
      }
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }
}
