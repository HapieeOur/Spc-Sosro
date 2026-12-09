import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/utils/transaction_location_parser.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/models/stock_transaction_detail.dart';
import 'package:spc_sosro/screens/admin/all_transactions_screen.dart';

void main() {
  group('TransactionLocationInfo.parse', () {
    test('extracts blockLabel and code from structured Lokasi note', () {
      final info = TransactionLocationInfo.parse('Lokasi: Blok A - Rak 01 [A-01]');
      expect(info.hasLocation, isTrue);
      expect(info.blockLabel, 'Blok A - Rak 01');
      expect(info.code, 'A-01');
      expect(info.extraNote, isNull);
    });

    test('separates extraNote after bullet separator', () {
      final info = TransactionLocationInfo.parse(
        'Lokasi: Blok B - Baris 02 [PLT-B02] • Titipan shift pagi',
      );
      expect(info.hasLocation, isTrue);
      expect(info.blockLabel, 'Blok B - Baris 02');
      expect(info.code, 'PLT-B02');
      expect(info.extraNote, 'Titipan shift pagi');
    });

    test('keeps legacy non-location note intact with hasLocation false', () {
      final info = TransactionLocationInfo.parse('SJ-2026/04/001 - Truk B 9123 SOS');
      expect(info.hasLocation, isFalse);
      expect(info.blockLabel, isNull);
      expect(info.extraNote, 'SJ-2026/04/001 - Truk B 9123 SOS');
    });
  });

  group('AllTransactionsScreen card layout & block display', () {
    testWidgets('renders long voided transaction number and block badge on 360px phone without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sampleTransactions = [
        StockTransaction(
          id: 'tx-legacy',
          transactionNo: 'SPC/IN/20261110/000006',
          transactionType: TransactionType.stockIn,
          transactionDate: DateTime(2026, 11, 10),
          operatorId: 'op-1',
          operatorNameSnapshot: 'ali poernoemo',
          note: 'SJ-2026/04/001 - Truk B 9123 SOS',
          status: TransactionStatus.voided,
          totalBoxes: 289,
          totalPalletEquivalent: 2.41,
          clientRequestId: 'c-1',
          createdAt: DateTime(2026, 11, 10, 10, 0),
          details: const [
            StockTransactionDetail(
              id: 'd-1',
              transactionId: 'tx-legacy',
              lineNo: 1,
              productId: 'p-1',
              productCodeSnapshot: 'TBS-220',
              productNameSnapshot: 'Teh Botol Sosro Kotak 220ml',
              rowsPerPalletSnapshot: 12,
              boxesPerRowSnapshot: 10,
              fullPallets: 2,
              looseRows: 4,
              looseBoxes: 9,
              totalBoxes: 289,
            ),
          ],
        ),
        StockTransaction(
          id: 'tx-with-block',
          transactionNo: 'SPC/IN/20261207/000007',
          transactionType: TransactionType.stockIn,
          transactionDate: DateTime(2026, 12, 7),
          operatorId: 'op-1',
          operatorNameSnapshot: 'ali poernoemo',
          note: 'Lokasi: Blok A - Rak 01 [A-01]',
          status: TransactionStatus.posted,
          totalBoxes: 70,
          totalPalletEquivalent: 1.0,
          clientRequestId: 'c-2',
          createdAt: DateTime(2026, 12, 7, 11, 0),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminTransactionsProvider.overrideWith((ref) async => sampleTransactions),
          ],
          child: const MaterialApp(
            home: AllTransactionsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Collapsed date boxes must render without overflow on 360px phone
      expect(tester.takeException(), isNull);
      expect(find.textContaining('07 Des 2026'), findsOneWidget);
      expect(find.textContaining('10 Nov 2026'), findsOneWidget);

      // Tap both date boxes to expand and verify expanded cards also have zero overflow
      await tester.tap(find.textContaining('07 Des 2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('10 Nov 2026'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Blok A - Rak 01'), findsOneWidget);
      expect(find.text('Blok: Belum tercatat'), findsOneWidget);
    });
  });
}
