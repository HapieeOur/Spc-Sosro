import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/models/pallet_model.dart';
import 'package:spc_sosro/providers/pallet_provider.dart';
import 'package:spc_sosro/screens/admin/pallets_screen.dart';

void main() {
  testWidgets('PalletsScreen hides Tipe Palet, Susun per Palet, Dus per Susun, and Status in list and form', (tester) async {
    final samplePallets = [
      PalletItem(
        id: 'plt-1',
        code: 'PLT-A01',
        block: 'Blok A',
        row: 'Baris 01',
        notes: 'Dekat pintu loading',
        createdAt: DateTime(2026, 1, 1),
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          warehousePalletsProvider.overrideWith((ref) async => samplePallets),
        ],
        child: const MaterialApp(
          home: PalletsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // List card shows code, block-row, notes, and hides status/capacity/pallet-type
    expect(find.text('PLT-A01'), findsOneWidget);
    expect(find.text('Blok A - Baris 01'), findsOneWidget);
    expect(find.text('Dekat pintu loading'), findsOneWidget);
    expect(find.text('Tersedia'), findsNothing);
    expect(find.text('Terisi'), findsNothing);
    expect(find.text('Maintenance'), findsNothing);
    expect(find.textContaining('susun ×'), findsNothing);

    // Open Add Pallet modal
    await tester.tap(find.text('Tambah Palet'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Master Palet'), findsOneWidget);
    expect(find.text('Kode Palet'), findsOneWidget);
    expect(find.text('Blok'), findsOneWidget);
    expect(find.text('Baris / Rak'), findsOneWidget);
    expect(find.text('Catatan (Opsional)'), findsOneWidget);

    // Removed fields must NOT appear
    expect(find.text('Tipe Palet'), findsNothing);
    expect(find.text('Susun per Palet'), findsNothing);
    expect(find.text('Dus per Susun'), findsNothing);
    expect(find.textContaining('Total Kapasitas Dus'), findsNothing);
    expect(find.text('Status Palet'), findsNothing);
  });
}
