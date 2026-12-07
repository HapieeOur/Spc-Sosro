import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/repositories/stock_repository.dart';

StockTransaction _makeTx({
  required String id,
  required TransactionType type,
  required DateTime date,
  required int boxes,
  TransactionStatus status = TransactionStatus.posted,
}) {
  return StockTransaction(
    id: id,
    transactionNo: 'TRX-$id',
    transactionType: type,
    transactionDate: date,
    operatorId: 'op-1',
    operatorNameSnapshot: 'Operator',
    status: status,
    totalBoxes: boxes,
    totalPalletEquivalent: boxes / 70.0,
    clientRequestId: 'req-$id',
    createdAt: date,
  );
}

void main() {
  group('StockRepository.aggregateMonthlyTrends', () {
    test('aggregates 6 months across year boundary, excludes voided, keeps empty months at 0', () {
      final now = DateTime(2026, 2, 15);
      final transactions = [
        _makeTx(id: '1', type: TransactionType.stockIn, date: DateTime(2025, 9, 10), boxes: 100),
        _makeTx(id: '2', type: TransactionType.stockOut, date: DateTime(2025, 9, 25), boxes: 40),
        // October intentionally empty -> MUST be 0, NOT fake projection
        _makeTx(id: '3', type: TransactionType.stockIn, date: DateTime(2025, 11, 5), boxes: 200),
        // Voided should be excluded
        _makeTx(
          id: '4',
          type: TransactionType.stockIn,
          date: DateTime(2025, 11, 6),
          boxes: 999,
          status: TransactionStatus.voided,
        ),
        _makeTx(id: '5', type: TransactionType.stockIn, date: DateTime(2026, 2, 1), boxes: 50),
        _makeTx(id: '6', type: TransactionType.stockOut, date: DateTime(2026, 2, 10), boxes: 25),
      ];

      final trends = StockRepository.aggregateMonthlyTrends(
        transactions,
        now: now,
        monthCount: 6,
      );

      expect(trends, hasLength(6));
      // Order: Sep 2025, Oct 2025, Nov 2025, Dec 2025, Jan 2026, Feb 2026
      expect(trends[0].year, 2025);
      expect(trends[0].month, 9);
      expect(trends[0].inBoxes, 100);
      expect(trends[0].outBoxes, 40);

      expect(trends[1].year, 2025);
      expect(trends[1].month, 10);
      expect(trends[1].inBoxes, 0);
      expect(trends[1].outBoxes, 0);

      expect(trends[2].year, 2025);
      expect(trends[2].month, 11);
      expect(trends[2].inBoxes, 200);
      expect(trends[2].outBoxes, 0);

      expect(trends[5].year, 2026);
      expect(trends[5].month, 2);
      expect(trends[5].inBoxes, 50);
      expect(trends[5].outBoxes, 25);
    });
  });
}
