import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/models/warehouse_location.dart';
import 'package:spc_sosro/services/qr_export_service.dart';
import 'package:spc_sosro/widgets/qr_code_widget.dart';

void main() {
  final sampleLocations = [
    WarehouseLocation(
      id: 'loc-1',
      block: 'Blok A',
      rack: 'Rak 01',
      code: 'A-01',
      description: 'Zona Teh Botol',
      createdAt: DateTime(2026, 1, 1),
    ),
    WarehouseLocation(
      id: 'pallet-PLT-B01',
      block: 'Blok B',
      rack: 'Baris 01',
      code: 'PLT-B01',
      description: 'Palet Plastik HDPE • Kapasitas 96 dus',
      createdAt: DateTime(2026, 1, 1),
    ),
  ];

  group('Task 4: Search inside QrScanModal', () {
    testWidgets('filters location & pallet chips live when typing in search bar', (tester) async {
      WarehouseLocation? picked;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QrScanModal(
              locations: sampleLocations,
              onLocationSelected: (loc) => picked = loc,
              enableCamera: false,
            ),
          ),
        ),
      );

      expect(find.widgetWithText(ActionChip, 'Blok A - Rak 01'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'PLT-B01 (Blok B - Baris 01)'), findsOneWidget);

      final searchField = find.byKey(const Key('qr_search_field'));
      expect(searchField, findsOneWidget);

      await tester.enterText(searchField, 'PLT-B01');
      await tester.pump();

      expect(find.widgetWithText(ActionChip, 'Blok A - Rak 01'), findsNothing);
      final targetChip = find.widgetWithText(ActionChip, 'PLT-B01 (Blok B - Baris 01)');
      expect(targetChip, findsOneWidget);

      await tester.tap(targetChip);
      await tester.pump();

      expect(picked?.code, 'PLT-B01');
    });
  });

  group('Task 5: QR Code Export & Printable Dialog', () {
    test('QrExportService.buildFileName sanitizes label to PNG file name', () {
      expect(
        QrExportService.buildFileName('Blok A / Rak 01: Teh'),
        'QR_Blok_A_Rak_01_Teh.png',
      );
      expect(
        QrExportService.buildFileName('   '),
        'QR_SPC_Sosro.png',
      );
    });

    testWidgets('QrCodeDialog shows PrintableQrCard, Unduh Foto, and Bagikan buttons', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QrCodeDialog(location: sampleLocations.first),
          ),
        ),
      );

      expect(find.byType(PrintableQrCard), findsOneWidget);
      expect(find.text('Unduh Foto'), findsOneWidget);
      expect(find.text('Bagikan'), findsOneWidget);
    });
  });
}
