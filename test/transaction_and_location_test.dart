import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/utils/transaction_filter.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/models/stock_transaction_detail.dart';
import 'package:spc_sosro/models/warehouse_location.dart';

void main() {
  group('StockTransaction detail parsing', () {
    Map<String, dynamic> baseTxJson() => {
          'id': 'tx-1',
          'transaction_no': 'TRX-2026-001',
          'transaction_type': 'in',
          'transaction_date': '2026-12-01',
          'operator_id': 'op-1',
          'operator_name_snapshot': 'Budi Santoso',
          'note': 'Lokasi: Blok A - Rak 01 [A-01]',
          'status': 'posted',
          'total_boxes': 70,
          'total_pallet_equivalent': 1.0,
          'client_request_id': 'req-1',
          'created_at': '2026-12-01T10:00:00.000Z',
        };

    final detailJson = {
      'id': 'det-1',
      'transaction_id': 'tx-1',
      'line_no': 1,
      'product_id': 'prod-1',
      'product_code_snapshot': 'TBS-250',
      'product_name_snapshot': 'Teh Botol Sosro Kotak 250ml',
      'rows_per_pallet_snapshot': 7,
      'boxes_per_row_snapshot': 10,
      'full_pallets': 1,
      'loose_rows': 0,
      'loose_boxes': 0,
      'total_boxes': 70,
    };

    test('parses PostgREST stock_transaction_details relation key', () {
      final json = {
        ...baseTxJson(),
        'stock_transaction_details': [detailJson],
      };
      final tx = StockTransaction.fromJson(json);
      expect(tx.details.length, 1);
      expect(tx.details.first.productNameSnapshot, 'Teh Botol Sosro Kotak 250ml');
      expect(tx.details.first.productCodeSnapshot, 'TBS-250');
    });

    test('parses fallback details key safely when null', () {
      final tx = StockTransaction.fromJson(baseTxJson());
      expect(tx.details, isEmpty);
    });
  });

  group('filterTransactions', () {
    final tx1 = StockTransaction(
      id: 'tx-1',
      transactionNo: 'IN-2026-001',
      transactionType: TransactionType.stockIn,
      transactionDate: DateTime(2026, 12, 1),
      operatorId: 'op-1',
      operatorNameSnapshot: 'Andi Wijaya',
      note: 'Lokasi: Blok A - Rak 01 [A-01]',
      status: TransactionStatus.posted,
      totalBoxes: 70,
      totalPalletEquivalent: 1.0,
      clientRequestId: 'c-1',
      createdAt: DateTime(2026, 12, 1, 8, 0),
      details: const [
        StockTransactionDetail(
          id: 'd-1',
          transactionId: 'tx-1',
          lineNo: 1,
          productId: 'p-1',
          productCodeSnapshot: 'TBS-250',
          productNameSnapshot: 'Teh Botol Sosro Kotak',
          rowsPerPalletSnapshot: 7,
          boxesPerRowSnapshot: 10,
          fullPallets: 1,
          looseRows: 0,
          looseBoxes: 0,
          totalBoxes: 70,
        ),
      ],
    );

    final tx2 = StockTransaction(
      id: 'tx-2',
      transactionNo: 'OUT-2026-002',
      transactionType: TransactionType.stockOut,
      transactionDate: DateTime(2026, 12, 2),
      operatorId: 'op-2',
      operatorNameSnapshot: 'Siti Aminah',
      note: null,
      status: TransactionStatus.voided,
      totalBoxes: 30,
      totalPalletEquivalent: 0.5,
      clientRequestId: 'c-2',
      createdAt: DateTime(2026, 12, 2, 9, 0),
      details: const [
        StockTransactionDetail(
          id: 'd-2',
          transactionId: 'tx-2',
          lineNo: 1,
          productId: 'p-2',
          productCodeSnapshot: 'FRT-APL',
          productNameSnapshot: 'Fruit Tea Apel',
          rowsPerPalletSnapshot: 6,
          boxesPerRowSnapshot: 10,
          fullPallets: 0,
          looseRows: 3,
          looseBoxes: 0,
          totalBoxes: 30,
        ),
      ],
    );

    test('matches product name, product code, operator, note, and transaction no case-insensitively', () {
      final list = [tx1, tx2];
      expect(filterTransactions(list, searchQuery: ''), hasLength(2));
      expect(filterTransactions(list, searchQuery: 'fruit tea'), [tx2]);
      expect(filterTransactions(list, searchQuery: 'tbs-250'), [tx1]);
      expect(filterTransactions(list, searchQuery: 'siti'), [tx2]);
      expect(filterTransactions(list, searchQuery: 'blok a'), [tx1]);
      expect(filterTransactions(list, searchQuery: 'out-2026'), [tx2]);
    });

    test('filters by status cleanly alongside search query', () {
      final list = [tx1, tx2];
      expect(
        filterTransactions(list, searchQuery: '', status: TransactionStatus.voided),
        [tx2],
      );
      expect(
        filterTransactions(list, searchQuery: 'teh botol', status: TransactionStatus.voided),
        isEmpty,
      );
    });
  });

  group('filterLocations', () {
    final locations = [
      WarehouseLocation(
        id: '1',
        block: 'Blok A',
        rack: 'Rak 01',
        code: 'A-01',
        description: 'Zona Teh Botol Kotak',
        createdAt: DateTime(2026, 1, 1),
      ),
      WarehouseLocation(
        id: '2',
        block: 'Blok B',
        rack: 'Baris 02',
        code: 'PLT-B02',
        description: null,
        createdAt: DateTime(2026, 1, 1),
      ),
    ];

    test('filters locations across block, rack, code, and nullable description', () {
      expect(filterLocations(locations, ''), hasLength(2));
      expect(filterLocations(locations, 'plt-b02').map((e) => e.id), ['2']);
      expect(filterLocations(locations, 'teh botol').map((e) => e.id), ['1']);
      expect(filterLocations(locations, 'rak 01').map((e) => e.id), ['1']);
      expect(filterLocations(locations, 'tidak ada'), isEmpty);
    });
  });
}
