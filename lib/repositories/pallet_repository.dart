import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spc_sosro/models/pallet_model.dart';
import 'package:spc_sosro/services/supabase_service.dart';

class PalletRepository {
  static const _palletsKey = 'warehouse_pallets';

  List<PalletItem> _getDefaultPallets() {
    return [
      PalletItem(
        id: 'plt-01',
        code: 'PLT-A01',
        name: 'Palet Kayu Standar',
        block: 'Blok A',
        row: 'Baris 01',
        maxRows: 7,
        boxesPerRow: 10,
        totalCapacity: 70,
        status: 'Tersedia',
        notes: 'Kapasitas 70 dus',
        createdAt: DateTime(2026, 1, 1),
      ),
      PalletItem(
        id: 'plt-02',
        code: 'PLT-A02',
        name: 'Palet Kayu Standar',
        block: 'Blok A',
        row: 'Baris 02',
        maxRows: 7,
        boxesPerRow: 10,
        totalCapacity: 70,
        status: 'Terisi',
        assignedProduct: 'Teh Botol Sosro Kotak 250ml',
        notes: 'Terisi penuh',
        createdAt: DateTime(2026, 1, 1),
      ),
      PalletItem(
        id: 'plt-03',
        code: 'PLT-B01',
        name: 'Palet Plastik HDPE',
        block: 'Blok B',
        row: 'Baris 01',
        maxRows: 8,
        boxesPerRow: 12,
        totalCapacity: 96,
        status: 'Tersedia',
        notes: 'Kapasitas ekstra 96 dus',
        createdAt: DateTime(2026, 1, 1),
      ),
      PalletItem(
        id: 'plt-04',
        code: 'PLT-C01',
        name: 'Palet Kayu Standar',
        block: 'Blok C',
        row: 'Baris 01',
        maxRows: 6,
        boxesPerRow: 8,
        totalCapacity: 48,
        status: 'Tersedia',
        notes: 'Kapasitas 48 dus',
        createdAt: DateTime(2026, 1, 1),
      ),
    ];
  }

  Future<List<PalletItem>> getPallets() async {
    List<PalletItem>? localList;
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(_palletsKey);
      if (str != null && str.isNotEmpty) {
        final list = jsonDecode(str) as List;
        localList = list.map((e) => PalletItem.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}

    try {
      final response = await SupabaseService.client
          .from('app_settings')
          .select('value')
          .eq('key', _palletsKey)
          .maybeSingle();

      if (response != null && response['value'] != null) {
        final val = response['value'];
        final List rawList = val is String ? jsonDecode(val) : (val as List);
        final remoteList = rawList.map((e) => PalletItem.fromJson(e as Map<String, dynamic>)).toList();

        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_palletsKey, jsonEncode(remoteList.map((e) => e.toJson()).toList()));
        } catch (_) {}

        return remoteList;
      }
    } catch (_) {}

    if (localList != null && localList.isNotEmpty) {
      return localList;
    }

    final defaults = _getDefaultPallets();
    await savePallets(defaults);
    return defaults;
  }

  Future<void> savePallets(List<PalletItem> pallets) async {
    final jsonList = pallets.map((e) => e.toJson()).toList();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_palletsKey, jsonEncode(jsonList));
    } catch (_) {}

    try {
      await SupabaseService.client.rpc(
        'admin_update_settings',
        params: {'p_key': _palletsKey, 'p_value': jsonList},
      );
    } catch (_) {
      try {
        await SupabaseService.client.from('app_settings').upsert({
          'key': _palletsKey,
          'value': jsonList,
        });
      } catch (_) {}
    }
  }

  Future<void> addPallet(PalletItem pallet) async {
    final list = await getPallets();
    list.removeWhere((p) => p.id == pallet.id || p.code.toLowerCase() == pallet.code.toLowerCase());
    list.insert(0, pallet);
    await savePallets(list);
  }

  Future<void> updatePallet(PalletItem pallet) async {
    final list = await getPallets();
    final idx = list.indexWhere((p) => p.id == pallet.id);
    if (idx >= 0) {
      list[idx] = pallet;
    } else {
      list.insert(0, pallet);
    }
    await savePallets(list);
  }

  Future<void> deletePallet(String palletId) async {
    final list = await getPallets();
    list.removeWhere((p) => p.id == palletId);
    await savePallets(list);
  }
}
