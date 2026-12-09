import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/utils/transaction_date_grouper.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/screens/admin/all_transactions_screen.dart';

StockTransaction _makeGroupTx({
  required String id,
  required String no,
  required TransactionType type,
  required DateTime date,
  required DateTime createdAt,
  required int boxes,
  TransactionStatus status = TransactionStatus.posted,
}) {
  return StockTransaction(
    id: id,
    transactionNo: no,
    transactionType: type,
    transactionDate: date,
    operatorId: 'op-1',
    operatorNameSnapshot: 'ali',
    status: status,
    totalBoxes: boxes,
    totalPalletEquivalent: boxes / 50.0,
    clientRequestId: 'req-$id',
    createdAt: createdAt,
  );
}

void main() {
  group('groupTransactionsByDate', () {
    test('groups transactions by day, sorts newest date and newest createdAt first, and sums posted boxes', () {
      final txs = [
        _makeGroupTx(
          id: '1',
          no: 'SPC/IN/20261110/000001',
          type: TransactionType.stockIn,
          date: DateTime(2026, 11, 10),
          createdAt: DateTime(2026, 11, 10, 8, 0),
          boxes: 120,
        ),
        _makeGroupTx(
          id: '2',
          no: 'SPC/IN/20261110/000002',
          type: TransactionType.stockIn,
          date: DateTime(2026, 11, 10),
          createdAt: DateTime(2026, 11, 10, 14, 30),
          boxes: 50,
          status: TransactionStatus.voided,
        ),
        _makeGroupTx(
          id: '3',
          no: 'SPC/IN/20261208/000008',
          type: TransactionType.stockIn,
          date: DateTime(2026, 12, 8),
          createdAt: DateTime(2026, 12, 8, 9, 0),
          boxes: 548,
        ),
        _makeGroupTx(
          id: '4',
          no: 'SPC/OUT/20261208/000009',
          type: TransactionType.stockOut,
          date: DateTime(2026, 12, 8),
          createdAt: DateTime(2026, 12, 8, 15, 0),
          boxes: 100,
        ),
      ];

      final groups = groupTransactionsByDate(txs);

      expect(groups, hasLength(2));
      // Newest day first: 2026-12-08
      expect(groups[0].dateKey, '2026-12-08');
      expect(groups[0].totalCount, 2);
      expect(groups[0].postedInBoxes, 548);
      expect(groups[0].postedOutBoxes, 100);
      expect(groups[0].transactions.first.id, '4'); // newest createdAt first

      // Second day: 2026-11-10
      expect(groups[1].dateKey, '2026-11-10');
      expect(groups[1].totalCount, 2);
      expect(groups[1].postedInBoxes, 120); // voided 50 excluded
      expect(groups[1].voidedCount, 1);
      expect(groups[1].transactions.first.id, '2'); // newest createdAt first
    });
  });

  testWidgets('AllTransactionsScreen collapses same-day transactions into 1 date box and expands on tap', (tester) async {
    final txs = [
      _makeGroupTx(
        id: '1',
        no: 'SPC/IN/20261110/000001',
        type: TransactionType.stockIn,
        date: DateTime(2026, 11, 10),
        createdAt: DateTime(2026, 11, 10, 8, 0),
        boxes: 120,
      ),
      _makeGroupTx(
        id: '2',
        no: 'SPC/IN/20261110/000002',
        type: TransactionType.stockIn,
        date: DateTime(2026, 11, 10),
        createdAt: DateTime(2026, 11, 10, 10, 0),
        boxes: 80,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          adminTransactionsProvider.overrideWith((ref) async => txs),
        ],
        child: const MaterialApp(home: AllTransactionsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Initially collapsed: date box visible, individual tx numbers hidden
    expect(find.textContaining('10 Nov 2026'), findsOneWidget);
    expect(find.textContaining('2 Transaksi'), findsOneWidget);
    expect(find.text('+200 Dus Masuk'), findsOneWidget);
    expect(find.text('SPC/IN/20261110/000001'), findsNothing);
    expect(find.text('SPC/IN/20261110/000002'), findsNothing);

    // Tap date box to expand
    await tester.tap(find.textContaining('10 Nov 2026'));
    await tester.pumpAndSettle();

    expect(find.text('SPC/IN/20261110/000001'), findsOneWidget);
    expect(find.text('SPC/IN/20261110/000002'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
