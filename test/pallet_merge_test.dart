import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/models/pallet_model.dart';
import 'package:spc_sosro/models/warehouse_location.dart';

void main() {
  group('PalletItem unification & integration', () {
    final pallet = PalletItem(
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
    );

    test('toWarehouseLocation maps pallet block, row, code, and description', () {
      final loc = pallet.toWarehouseLocation();
      expect(loc.id, 'pallet-PLT-A01');
      expect(loc.block, 'Blok A');
      expect(loc.rack, 'Baris 01');
      expect(loc.code, 'PLT-A01');
      expect(loc.description, contains('Palet Kayu Standar'));
      expect(loc.description, contains('70 dus'));
    });

    test('mergeWarehouseLocations appends pallets without duplicating identical codes', () {
      final existing = [
        WarehouseLocation(
          id: 'loc-1',
          block: 'Blok A',
          rack: 'Rak 01',
          code: 'A-01',
          createdAt: DateTime(2026, 1, 1),
        ),
        WarehouseLocation(
          id: 'loc-dup',
          block: 'Blok A',
          rack: 'Baris 01',
          code: 'PLT-A01',
          createdAt: DateTime(2026, 1, 1),
        ),
      ];

      final secondPallet = pallet.copyWith(
        id: 'plt-02',
        code: 'PLT-B01',
        block: 'Blok B',
        row: 'Baris 01',
      );

      final merged = mergeWarehouseLocations(existing, [pallet, secondPallet]);
      expect(merged.map((e) => e.code).toList(), ['A-01', 'PLT-A01', 'PLT-B01']);
    });
  });
}
