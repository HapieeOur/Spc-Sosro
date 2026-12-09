import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];

  static DateTime toWib(DateTime date) {
    final utc = date.isUtc ? date : date.toUtc();
    return utc.add(const Duration(hours: 7));
  }

  static String formatDate(DateTime date) {
    final wib = toWib(date);
    try {
      return DateFormat('dd MMM yyyy', 'id_ID').format(wib);
    } catch (_) {
      final day = wib.day.toString().padLeft(2, '0');
      final month = _months[wib.month - 1];
      return '$day $month ${wib.year}';
    }
  }

  static String formatDateTime(DateTime date, {bool showWib = true}) {
    final wib = toWib(date);
    try {
      final formatted = DateFormat('dd MMM yyyy, HH.mm', 'id_ID').format(wib);
      return showWib ? '$formatted WIB' : formatted;
    } catch (_) {
      final day = wib.day.toString().padLeft(2, '0');
      final month = _months[wib.month - 1];
      final hour = wib.hour.toString().padLeft(2, '0');
      final minute = wib.minute.toString().padLeft(2, '0');
      final formatted = '$day $month ${wib.year}, $hour.$minute';
      return showWib ? '$formatted WIB' : formatted;
    }
  }

  /// Memformat tanggal transaksi beserta jam pencatatan realtime (WIB).
  /// Kolom `transaction_date` di PostgreSQL bertipe DATE (tanpa jam / 00:00),
  /// sehingga jam & menit diambil dari `createdAt` (TIMESTAMPTZ) agar akurat.
  static String formatTransactionDateTime(
    DateTime transactionDate,
    DateTime createdAt, {
    bool showWib = true,
  }) {
    final createdWib = toWib(createdAt);
    final hasExplicitTime =
        transactionDate.hour != 0 ||
        transactionDate.minute != 0 ||
        transactionDate.second != 0;

    final DateTime effectiveWib;
    if (hasExplicitTime) {
      effectiveWib = toWib(transactionDate);
    } else {
      effectiveWib = DateTime.utc(
        transactionDate.year,
        transactionDate.month,
        transactionDate.day,
        createdWib.hour,
        createdWib.minute,
        createdWib.second,
      );
    }

    try {
      final formatted = DateFormat('dd MMM yyyy, HH.mm', 'id_ID').format(effectiveWib);
      return showWib ? '$formatted WIB' : formatted;
    } catch (_) {
      final day = effectiveWib.day.toString().padLeft(2, '0');
      final month = _months[effectiveWib.month - 1];
      final hour = effectiveWib.hour.toString().padLeft(2, '0');
      final minute = effectiveWib.minute.toString().padLeft(2, '0');
      final formatted = '$day $month ${effectiveWib.year}, $hour.$minute';
      return showWib ? '$formatted WIB' : formatted;
    }
  }

  /// Format rentang tanggal: 01 Okt 2026 - 23 Okt 2026
  static String formatDateRange(DateTime start, DateTime end) {
    return '${formatDate(start)} - ${formatDate(end)}';
  }
}
