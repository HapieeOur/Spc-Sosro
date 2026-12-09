import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/utils/block_stock_calculator.dart';
import 'package:spc_sosro/models/pallet_model.dart';
import 'package:spc_sosro/models/product.dart';
import 'package:spc_sosro/models/stock_summary.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/models/stock_transaction_detail.dart';
import 'package:spc_sosro/models/warehouse_location.dart';
import 'package:spc_sosro/providers/dashboard_provider.dart';
import 'package:spc_sosro/providers/location_provider.dart';
import 'package:spc_sosro/providers/pallet_provider.dart';
import 'package:spc_sosro/providers/products_provider.dart';
import 'package:spc_sosro/providers/transaction_form_provider.dart';
import 'package:spc_sosro/repositories/location_repository.dart';
import 'package:spc_sosro/repositories/pallet_repository.dart';
import 'package:spc_sosro/repositories/transaction_repository.dart';
import 'package:spc_sosro/screens/user/transaction_form_screen.dart';
import 'package:spc_sosro/widgets/stock_detail_sheet.dart';

class _StubLocationRepo extends LocationRepository {
  @override
  Future<List<WarehouseLocation>> getLocations() async => [
        WarehouseLocation(
          id: 'loc-a1',
          block: 'Blok A',
          rack: 'Rak 01',
          code: 'A-01',
          createdAt: DateTime(2026, 1, 1),
        ),
      ];
}

class _StubPalletRepo extends PalletRepository {
  @override
  Future<List<PalletItem>> getPallets() async => const [];
}

class _StubTxRepo extends TransactionRepository {}

StockTransaction _buildTx({
  required String id,
  required TransactionType type,
  required String productId,
  required int boxes,
  String? note,
  TransactionStatus status = TransactionStatus.posted,
}) {
  return StockTransaction(
    id: id,
    transactionNo: 'SPC-$id',
    transactionType: type,
    transactionDate: DateTime(2026, 12, 8),
    operatorId: 'op-1',
    operatorNameSnapshot: 'Operator',
    note: note,
    status: status,
    totalBoxes: boxes,
    totalPalletEquivalent: boxes / 50.0,
    clientRequestId: 'req-$id',
    createdAt: DateTime(2026, 12, 8, 10, 0),
    details: [
      StockTransactionDetail(
        id: 'det-$id',
        transactionId: id,
        lineNo: 1,
        productId: productId,
        productCodeSnapshot: 'PAB1500',
        productNameSnapshot: 'Botol Prima a1500ml',
        rowsPerPalletSnapshot: 5,
        boxesPerRowSnapshot: 10,
        fullPallets: boxes ~/ 50,
        looseRows: (boxes % 50) ~/ 10,
        looseBoxes: boxes % 10,
        totalBoxes: boxes,
      ),
    ],
  );
}

void main() {
  group('calculateProductBlockBreakdown', () {
    test('calculates net stock per block (in - out), marks depleted blocks, includes untouched master blocks, and excludes voided', () {
      final masters = [
        WarehouseLocation(
          id: '1',
          block: 'Blok A',
          rack: 'Rak 01',
          code: 'A-01',
          createdAt: DateTime(2026, 1, 1),
        ),
        WarehouseLocation(
          id: '2',
          block: 'Blok A',
          rack: 'Rak 02',
          code: 'A-02',
          createdAt: DateTime(2026, 1, 1),
        ),
        WarehouseLocation(
          id: '3',
          block: 'Loading',
          rack: 'Jalur 01',
          code: 'LD-01',
          createdAt: DateTime(2026, 1, 1),
        ),
      ];

      final txs = [
        _buildTx(
          id: '1',
          type: TransactionType.stockIn,
          productId: 'prod-1',
          boxes: 548,
          note: 'Lokasi: Blok A - Rak 01 [A-01]',
        ),
        _buildTx(
          id: '2',
          type: TransactionType.stockOut,
          productId: 'prod-1',
          boxes: 61,
          note: 'Lokasi: Blok A - Rak 01 [A-01]',
        ),
        // Blok A-02 filled then fully emptied -> HABIS
        _buildTx(
          id: '3',
          type: TransactionType.stockIn,
          productId: 'prod-1',
          boxes: 100,
          note: 'Lokasi: Blok A - Rak 02 [A-02]',
        ),
        _buildTx(
          id: '4',
          type: TransactionType.stockOut,
          productId: 'prod-1',
          boxes: 100,
          note: 'Lokasi: Blok A - Rak 02 [A-02]',
        ),
        // Voided should be ignored
        _buildTx(
          id: '5',
          type: TransactionType.stockIn,
          productId: 'prod-1',
          boxes: 999,
          note: 'Lokasi: Blok A - Rak 01 [A-01]',
          status: TransactionStatus.voided,
        ),
        // Legacy tx without location
        _buildTx(
          id: '6',
          type: TransactionType.stockIn,
          productId: 'prod-1',
          boxes: 25,
          note: 'SJ lama tanpa blok',
        ),
      ];

      final breakdown = calculateProductBlockBreakdown(
        productId: 'prod-1',
        transactions: txs,
        masterLocations: masters,
      );

      expect(breakdown, hasLength(4));

      // First: A-01 with 487 dus (548 in - 61 out)
      expect(breakdown[0].code, 'A-01');
      expect(breakdown[0].inBoxes, 548);
      expect(breakdown[0].outBoxes, 61);
      expect(breakdown[0].netBoxes, 487);

      // Second: A-02 depleted (100 in - 100 out = 0)
      expect(breakdown[1].code, 'A-02');
      expect(breakdown[1].netBoxes, 0);
      expect(breakdown[1].isDepleted, isTrue);

      // Third: Loading LD-01 untouched master location (0 dus)
      expect(breakdown[2].code, 'LD-01');
      expect(breakdown[2].netBoxes, 0);
      expect(breakdown[2].isUntouched, isTrue);

      // Fourth: Unassigned legacy transactions
      expect(breakdown[3].hasLocation, isFalse);
      expect(breakdown[3].netBoxes, 25);

      // Search filter test
      final searchLoading = filterBlockBreakdowns(breakdown, 'loading');
      expect(searchLoading, hasLength(1));
      expect(searchLoading.first.code, 'LD-01');
    });
  });

  testWidgets('StockDetailSheet displays searchable per-block breakdown and filter chips', (tester) async {
    const product = StockSummary(
      productId: 'prod-1',
      code: 'PAB1500',
      name: 'Botol Prima a1500ml',
      rowsPerPallet: 5,
      boxesPerRow: 10,
      boxesPerPallet: 50,
      minStockBoxes: 600,
      openingBoxes: 0,
      inBoxes: 548,
      outBoxes: 61,
      stockBoxes: 487,
      fullPallets: 9,
      looseRows: 3,
      looseBoxes: 7,
      isLowStock: true,
    );

    const blocks = [
      BlockStockBreakdown(
        key: 'A-01',
        label: 'Blok A - Rak 01',
        code: 'A-01',
        inBoxes: 548,
        outBoxes: 61,
        netBoxes: 487,
        isFromMaster: true,
        hasLocation: true,
      ),
      BlockStockBreakdown(
        key: 'A-02',
        label: 'Blok A - Rak 02',
        code: 'A-02',
        inBoxes: 100,
        outBoxes: 100,
        netBoxes: 0,
        isFromMaster: true,
        hasLocation: true,
      ),
      BlockStockBreakdown(
        key: 'LD-01',
        label: 'Loading - Jalur 01',
        code: 'LD-01',
        inBoxes: 0,
        outBoxes: 0,
        netBoxes: 0,
        isFromMaster: true,
        hasLocation: true,
      ),
    ];

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StockDetailSheet(
            items: [product],
            productImages: {},
            title: 'Botol Prima a1500ml',
            initialBlockBreakdowns: blocks,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rincian Stok per Blok & Lokasi'), findsOneWidget);
    expect(find.text('Blok A - Rak 01'), findsOneWidget);
    expect(find.text('Blok A - Rak 02'), findsOneWidget);
    expect(find.text('Loading - Jalur 01'), findsOneWidget);
    expect(find.text('HABIS'), findsOneWidget);
    expect(find.text('KOSONG'), findsOneWidget);

    // Search for "Loading"
    await tester.enterText(find.byType(TextField), 'Loading');
    await tester.pumpAndSettle();

    expect(find.text('Loading - Jalur 01'), findsOneWidget);
    expect(find.text('Blok A - Rak 01'), findsNothing);

    // Clear search and test "Ada Stok" chip
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ada Stok (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Blok A - Rak 01'), findsOneWidget);
    expect(find.text('Blok A - Rak 02'), findsNothing);
    expect(find.text('Loading - Jalur 01'), findsNothing);
  });

  testWidgets('TransactionFormScreen shows Lokasi Keluar (Blok & Rak) and Scan QR for Barang Keluar', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeProductsProvider.overrideWith((ref) async => [
                Product(
                  id: 'prod-1',
                  code: 'PAB1500',
                  name: 'Botol Prima a1500ml',
                  rowsPerPallet: 5,
                  boxesPerRow: 10,
                  boxesPerPallet: 50,
                  minStockBoxes: 20,
                  isActive: true,
                  createdAt: DateTime(2026, 1, 1),
                  updatedAt: DateTime(2026, 1, 1),
                ),
              ]),
          stockSummaryProvider.overrideWith((ref) async => const []),
          locationRepositoryProvider.overrideWithValue(_StubLocationRepo()),
          palletRepositoryProvider.overrideWithValue(_StubPalletRepo()),
          transactionRepositoryProvider.overrideWithValue(_StubTxRepo()),
        ],
        child: const MaterialApp(
          home: TransactionFormScreen(type: TransactionType.stockOut),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Catat Barang Keluar'), findsOneWidget);
    expect(find.text('Lokasi Keluar (Blok & Rak)'), findsOneWidget);
    expect(find.text('Scan QR'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
