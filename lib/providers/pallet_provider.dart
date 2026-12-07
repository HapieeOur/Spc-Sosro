import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spc_sosro/models/pallet_model.dart';
import 'package:spc_sosro/models/warehouse_location.dart';
import 'package:spc_sosro/providers/location_provider.dart';
import 'package:spc_sosro/repositories/pallet_repository.dart';

final palletRepositoryProvider = Provider<PalletRepository>((ref) {
  return PalletRepository();
});

final warehousePalletsProvider = FutureProvider<List<PalletItem>>((ref) async {
  final repo = ref.watch(palletRepositoryProvider);
  return repo.getPallets();
});

/// Gabungan lokasi Blok & Rak serta Master Palet untuk Barang Masuk & Scan QR.
final combinedWarehouseLocationsProvider = FutureProvider<List<WarehouseLocation>>((ref) async {
  final locations = await ref.watch(warehouseLocationsProvider.future);
  final pallets = await ref.watch(warehousePalletsProvider.future);
  return mergeWarehouseLocations(locations, pallets);
});
