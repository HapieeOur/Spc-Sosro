import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spc_sosro/models/warehouse_location.dart';
import 'package:spc_sosro/repositories/location_repository.dart';

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  return LocationRepository();
});

final warehouseLocationsProvider = FutureProvider.autoDispose<List<WarehouseLocation>>((ref) async {
  final repo = ref.watch(locationRepositoryProvider);
  return repo.getLocations();
});
