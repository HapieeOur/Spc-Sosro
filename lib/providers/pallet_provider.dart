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

/// Daftar lokasi Blok & Rak untuk Barang Masuk, Barang Keluar, Scan QR, dan rincian blok.
/// Master Palet dinonaktifkan sementara sesuai permintaan klien;
/// jika dibutuhkan lagi, gabungkan kembali dengan `mergeWarehouseLocations(locations, pallets)`.
final combinedWarehouseLocationsProvider = FutureProvider.autoDispose<List<WarehouseLocation>>((ref) async {
  return ref.watch(warehouseLocationsProvider.future);
});
