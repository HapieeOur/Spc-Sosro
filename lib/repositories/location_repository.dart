import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spc_sosro/models/warehouse_location.dart';
import 'package:spc_sosro/services/supabase_service.dart';

class LocationRepository {
  static const _locationsKey = 'warehouse_locations';
  static final List<WarehouseLocation> _defaultLocations = [
    WarehouseLocation(
      id: 'loc-1',
      block: 'Blok A',
      rack: 'Rak 01',
      code: 'A-01',
      description: 'Zona Teh Botol Sosro Kaca & Kotak',
      createdAt: DateTime(2026, 1, 1),
    ),
    WarehouseLocation(
      id: 'loc-2',
      block: 'Blok A',
      rack: 'Rak 02',
      code: 'A-02',
      description: 'Zona Teh Botol Sosro Kotak 250ml',
      createdAt: DateTime(2026, 1, 1),
    ),
    WarehouseLocation(
      id: 'loc-3',
      block: 'Blok B',
      rack: 'Rak 01',
      code: 'B-01',
      description: 'Zona Fruit Tea Apple & Guava',
      createdAt: DateTime(2026, 1, 1),
    ),
    WarehouseLocation(
      id: 'loc-4',
      block: 'Blok B',
      rack: 'Rak 02',
      code: 'B-02',
      description: 'Zona Fruit Tea Blackcurrant & Freeze',
      createdAt: DateTime(2026, 1, 1),
    ),
    WarehouseLocation(
      id: 'loc-5',
      block: 'Blok C',
      rack: 'Rak 01',
      code: 'C-01',
      description: 'Zona Tebs & S-Tee',
      createdAt: DateTime(2026, 1, 1),
    ),
    WarehouseLocation(
      id: 'loc-6',
      block: 'Blok D',
      rack: 'Rak 01',
      code: 'D-01',
      description: 'Zona Air Mineral Prim-A',
      createdAt: DateTime(2026, 1, 1),
    ),
  ];

  static List<WarehouseLocation> _memoryCache = [];
  static bool _hasLoaded = false;

  Future<List<WarehouseLocation>> getLocations() async {
    List<WarehouseLocation>? localList;
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = prefs.getString(_locationsKey);
      if (str != null) {
        final decoded = jsonDecode(str) as List<dynamic>;
        localList = decoded
            .map(
              (e) => WarehouseLocation.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList();
      }
    } catch (_) {}

    try {
      final response = await SupabaseService.client
          .from('app_settings')
          .select('value')
          .eq('key', _locationsKey)
          .maybeSingle();

      if (response != null && response['value'] != null) {
        final val = response['value'];
        List<dynamic> list;
        if (val is String) {
          list = jsonDecode(val) as List<dynamic>;
        } else if (val is List) {
          list = val;
        } else {
          list = [];
        }

        final locs = list
            .map(
              (e) => WarehouseLocation.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList();
        _memoryCache = locs;
        _hasLoaded = true;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
            _locationsKey,
            jsonEncode(locs.map((e) => e.toJson()).toList()),
          );
        } catch (_) {}
        return locs;
      }
    } catch (_) {
      // Fallback to cache or defaults
    }

    if (localList != null) {
      _memoryCache = localList;
      _hasLoaded = true;
      return localList;
    }

    if (_hasLoaded) {
      return _memoryCache;
    }

    _memoryCache = List.from(_defaultLocations);
    _hasLoaded = true;
    return _memoryCache;
  }

  Future<void> saveLocations(List<WarehouseLocation> locations) async {
    _memoryCache = List.from(locations);
    _hasLoaded = true;
    final jsonList = locations.map((e) => e.toJson()).toList();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_locationsKey, jsonEncode(jsonList));
    } catch (_) {}

    try {
      await SupabaseService.client.rpc(
        'admin_update_settings',
        params: {
          'p_key': _locationsKey,
          'p_value': jsonList,
        },
      );
    } catch (_) {
      try {
        await SupabaseService.client.from('app_settings').upsert({
          'key': _locationsKey,
          'value': jsonList,
        });
      } catch (_) {}
    }
  }

  Future<void> addLocation(WarehouseLocation location) async {
    final current = await getLocations();
    final updated = [...current, location];
    await saveLocations(updated);
  }

  Future<void> updateLocation(WarehouseLocation location) async {
    final current = await getLocations();
    final index = current.indexWhere((l) => l.id == location.id);
    if (index >= 0) {
      final updated = [...current];
      updated[index] = location;
      await saveLocations(updated);
    }
  }

  Future<void> deleteLocation(String id) async {
    final current = await getLocations();
    final updated = current.where((l) => l.id != id).toList();
    await saveLocations(updated);
  }
}
