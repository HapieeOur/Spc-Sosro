import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/models/stock_transaction.dart';

/// Kelompok transaksi yang terjadi pada satu tanggal yang sama.
class DailyTransactionGroup {
  final DateTime date;
  final String dateKey;
  final List<StockTransaction> transactions;
  final int postedInBoxes;
  final int postedOutBoxes;
  final int inCount;
  final int outCount;
  final int voidedCount;

  const DailyTransactionGroup({
    required this.date,
    required this.dateKey,
    required this.transactions,
    required this.postedInBoxes,
    required this.postedOutBoxes,
    required this.inCount,
    required this.outCount,
    required this.voidedCount,
  });

  int get totalCount => transactions.length;
}

/// Mengelompokkan daftar [transactions] ke dalam kotak per tanggal (terbaru di atas).
/// Di dalam tiap tanggal, transaksi diurutkan dari yang paling baru (`createdAt` desc).
List<DailyTransactionGroup> groupTransactionsByDate(
  List<StockTransaction> transactions,
) {
  final grouped = <String, List<StockTransaction>>{};
  final keyToDate = <String, DateTime>{};

  for (final tx in transactions) {
    final localDate = tx.transactionDate.isUtc
        ? tx.transactionDate.toLocal()
        : tx.transactionDate;
    final dayOnly = DateTime(localDate.year, localDate.month, localDate.day);
    final key =
        '${dayOnly.year.toString().padLeft(4, '0')}-'
        '${dayOnly.month.toString().padLeft(2, '0')}-'
        '${dayOnly.day.toString().padLeft(2, '0')}';

    keyToDate[key] = dayOnly;
    grouped.putIfAbsent(key, () => <StockTransaction>[]).add(tx);
  }

  final groups = <DailyTransactionGroup>[];
  for (final entry in grouped.entries) {
    final dayTxs = List<StockTransaction>.from(entry.value)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    var postedInBoxes = 0;
    var postedOutBoxes = 0;
    var inCount = 0;
    var outCount = 0;
    var voidedCount = 0;

    for (final tx in dayTxs) {
      if (tx.transactionType == TransactionType.stockIn) {
        inCount++;
        if (tx.status == TransactionStatus.posted) {
          postedInBoxes += tx.totalBoxes;
        }
      } else {
        outCount++;
        if (tx.status == TransactionStatus.posted) {
          postedOutBoxes += tx.totalBoxes;
        }
      }
      if (tx.status == TransactionStatus.voided) {
        voidedCount++;
      }
    }

    groups.add(
      DailyTransactionGroup(
        date: keyToDate[entry.key]!,
        dateKey: entry.key,
        transactions: dayTxs,
        postedInBoxes: postedInBoxes,
        postedOutBoxes: postedOutBoxes,
        inCount: inCount,
        outCount: outCount,
        voidedCount: voidedCount,
      ),
    );
  }

  groups.sort((a, b) => b.date.compareTo(a.date));
  return groups;
}
