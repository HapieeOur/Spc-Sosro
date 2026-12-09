import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/models/stock_transaction.dart';
import 'package:spc_sosro/repositories/stock_repository.dart';

StockTransaction _makeDashboardTx({
  required String id,
  required TransactionType type,
  required DateTime date,
  required int boxes,
  double? palletEquivalent,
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
    totalPalletEquivalent: palletEquivalent ?? boxes / 70.0,
    clientRequestId: 'req-$id',
    createdAt: date,
  );
}

void main() {
  group('StockRepository.aggregateDashboardTransactions', () {
    test('sums today posted in/out boxes and pallets accurately while placing prior days in 7-day trend', () {
      final now = DateTime(2026, 12, 8, 20, 20);
      final transactions = [
        _makeDashboardTx(
          id: '1',
          type: TransactionType.stockIn,
          date: DateTime(2026, 12, 8, 8, 30),
          boxes: 140,
          palletEquivalent: 2.0,
        ),
        _makeDashboardTx(
          id: '2',
          type: TransactionType.stockIn,
          date: DateTime(2026, 12, 8, 14, 15),
          boxes: 70,
          palletEquivalent: 1.0,
        ),
        _makeDashboardTx(
          id: '3',
          type: TransactionType.stockOut,
          date: DateTime(2026, 12, 8, 16, 0),
          boxes: 35,
          palletEquivalent: 0.5,
        ),
        // Prior day transaction: should be in sevenDayTrend, NOT in today totals
        _makeDashboardTx(
          id: '4',
          type: TransactionType.stockIn,
          date: DateTime(2026, 12, 6, 10, 0),
          boxes: 500,
          palletEquivalent: 7.14,
        ),
      ];

      final res = StockRepository.aggregateDashboardTransactions(
        transactions,
        now: now,
      );

      expect(res.todayInBoxes, 210);
      expect(res.todayInPalletEquivalent, closeTo(3.0, 0.0001));
      expect(res.todayOutBoxes, 35);
      expect(res.todayOutPalletEquivalent, closeTo(0.5, 0.0001));

      expect(res.sevenDayTrend, hasLength(7));
      // Index 0 = 2026-12-02 ... Index 4 = 2026-12-06 ... Index 6 = 2026-12-08
      expect(res.sevenDayTrend[4].date, DateTime(2026, 12, 6));
      expect(res.sevenDayTrend[4].inBoxes, 500);
      expect(res.sevenDayTrend[4].outBoxes, 0);

      expect(res.sevenDayTrend[6].date, DateTime(2026, 12, 8));
      expect(res.sevenDayTrend[6].inBoxes, 210);
      expect(res.sevenDayTrend[6].outBoxes, 35);
    });

    test('excludes voided and corrected transactions from today totals and trend', () {
      final now = DateTime(2026, 12, 8, 12, 0);
      final transactions = [
        _makeDashboardTx(
          id: '1',
          type: TransactionType.stockIn,
          date: DateTime(2026, 12, 8, 9, 0),
          boxes: 100,
          palletEquivalent: 1.5,
          status: TransactionStatus.posted,
        ),
        _makeDashboardTx(
          id: '2',
          type: TransactionType.stockIn,
          date: DateTime(2026, 12, 8, 10, 0),
          boxes: 999,
          palletEquivalent: 10.0,
          status: TransactionStatus.voided,
        ),
        _makeDashboardTx(
          id: '3',
          type: TransactionType.stockOut,
          date: DateTime(2026, 12, 8, 11, 0),
          boxes: 500,
          palletEquivalent: 5.0,
          status: TransactionStatus.corrected,
        ),
      ];

      final res = StockRepository.aggregateDashboardTransactions(
        transactions,
        now: now,
      );

      expect(res.todayInBoxes, 100);
      expect(res.todayInPalletEquivalent, closeTo(1.5, 0.0001));
      expect(res.todayOutBoxes, 0);
      expect(res.todayOutPalletEquivalent, 0.0);
      expect(res.sevenDayTrend.last.inBoxes, 100);
      expect(res.sevenDayTrend.last.outBoxes, 0);
    });

    test('handles empty transaction list cleanly with 7 zeroed trend entries', () {
      final now = DateTime(2026, 12, 8, 9, 0);
      final res = StockRepository.aggregateDashboardTransactions(
        const [],
        now: now,
      );

      expect(res.todayInBoxes, 0);
      expect(res.todayOutBoxes, 0);
      expect(res.todayInPalletEquivalent, 0.0);
      expect(res.todayOutPalletEquivalent, 0.0);
      expect(res.sevenDayTrend, hasLength(7));
      for (final day in res.sevenDayTrend) {
        expect(day.inBoxes, 0);
        expect(day.outBoxes, 0);
      }
    });
  });

  group('StockRepository.resolveReferenceNow & StockTransaction.fromJson resilience', () {
    test('returns clientNow when clock matches server within 12 hours', () {
      final clientNow = DateTime(2026, 4, 15, 14, 0);
      final expiresAt =
          clientNow.toUtc().add(const Duration(minutes: 30)).millisecondsSinceEpoch ~/
              1000;

      final resolved = StockRepository.resolveReferenceNow(
        clientNow: clientNow,
        sessionExpiresAtSeconds: expiresAt,
      );

      expect(resolved, clientNow);
    });

    test('falls back to server WIB date when client clock drifts by months', () {
      final driftedClientNow = DateTime(2026, 12, 8, 20, 55);
      // Suppose real server time is 2026-04-15 13:55 UTC (20:55 WIB) -> expiresAt = +30m
      final serverIssuedUtc = DateTime.utc(2026, 4, 15, 13, 55);
      final expiresAt =
          serverIssuedUtc.add(const Duration(minutes: 30)).millisecondsSinceEpoch ~/
              1000;

      final resolved = StockRepository.resolveReferenceNow(
        clientNow: driftedClientNow,
        sessionExpiresAtSeconds: expiresAt,
      );

      expect(resolved.year, 2026);
      expect(resolved.month, 4);
      expect(resolved.day, 15);
    });

    test('StockTransaction.fromJson handles num total_boxes and nullable snapshot strings', () {
      final tx = StockTransaction.fromJson({
        'id': 'tx-1',
        'transaction_no': 'SPC-001',
        'transaction_type': 'in',
        'transaction_date': '2026-04-15',
        'operator_id': 'op-1',
        'operator_name_snapshot': null,
        'status': 'posted',
        'total_boxes': 140.0,
        'total_pallet_equivalent': 2,
        'client_request_id': null,
        'created_at': '2026-04-15T13:55:00Z',
      });

      expect(tx.transactionType, TransactionType.stockIn);
      expect(tx.status, TransactionStatus.posted);
      expect(tx.totalBoxes, 140);
      expect(tx.totalPalletEquivalent, 2.0);
      expect(tx.operatorNameSnapshot, '-');
      expect(tx.clientRequestId, '');
    });
  });
}
