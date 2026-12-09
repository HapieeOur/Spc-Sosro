import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/core/utils/date_formatter.dart';
import 'package:spc_sosro/core/utils/number_formatter.dart';
import 'package:spc_sosro/core/utils/quantity_calculator.dart';
import 'package:spc_sosro/core/utils/validators.dart';

void main() {
  group('QuantityCalculator Tests (Sosro WMS Standard)', () {
    test('calculateTotalBoxes calculates full pallet + loose rows + loose boxes', () {
      // 2 pallets * (5 rows * 10 boxes) = 100
      // 3 loose rows * 10 boxes = 30
      // 4 loose boxes = 4
      // Total = 134
      final total = QuantityCalculator.calculateTotalBoxes(
        fullPallets: 2,
        looseRows: 3,
        looseBoxes: 4,
        rowsPerPallet: 5,
        boxesPerRow: 10,
      );

      expect(total, 134);
    });

    test('calculateTotalBoxes returns 0 when all inputs are 0', () {
      final total = QuantityCalculator.calculateTotalBoxes(
        fullPallets: 0,
        looseRows: 0,
        looseBoxes: 0,
        rowsPerPallet: 5,
        boxesPerRow: 10,
      );

      expect(total, 0);
    });

    test('convertBoxesToDisplay converts boxes into pallets, rows, and boxes', () {
      // 137 boxes with 5 rows/pallet and 10 boxes/row (50 boxes/pallet)
      // 137 ~/ 50 = 2 pallets (100 boxes)
      // 37 % 50 = 37 remainder
      // 37 ~/ 10 = 3 rows (30 boxes)
      // 37 % 10 = 7 boxes
      final breakdown = QuantityCalculator.convertBoxesToDisplay(
        totalBoxes: 137,
        rowsPerPallet: 5,
        boxesPerRow: 10,
      );

      expect(breakdown.pallets, 2);
      expect(breakdown.rows, 3);
      expect(breakdown.boxes, 7);
    });

    test('boxesPerPallet multiplies rows and boxes correctly', () {
      final bpp = QuantityCalculator.boxesPerPallet(
        rowsPerPallet: 8,
        boxesPerRow: 12,
      );
      expect(bpp, 96);
    });
  });

  group('Validators Tests', () {
    test('validateEmail checks standard format', () {
      expect(Validators.validateEmail('operator@sosro.com'), isNull);
      expect(Validators.validateEmail(''), isNotNull);
      expect(Validators.validateEmail('invalid-email'), isNotNull);
    });

    test('validatePassword enforces min length 6', () {
      expect(Validators.validatePassword('password123'), isNull);
      expect(Validators.validatePassword('12345'), isNotNull);
      expect(Validators.validatePassword(''), isNotNull);
    });

    test('validateCorrectionReason enforces min length 10', () {
      expect(Validators.validateCorrectionReason('Salah hitung pallet 2'), isNull);
      expect(Validators.validateCorrectionReason('salah'), isNotNull);
    });
  });

  group('NumberFormatter Tests', () {
    test('formatNumber formats thousands with dot', () {
      expect(NumberFormatter.formatNumber(1500), '1.500');
      expect(NumberFormatter.formatNumber(1000000), '1.000.000');
    });

    test('formatDecimal formats with 2 decimals and comma', () {
      expect(NumberFormatter.formatDecimal(2.5), '2,50');
      expect(NumberFormatter.formatDecimal(10.0), '10,00');
    });
  });

  group('DateFormatter Tests', () {
    test('formatTransactionDateTime uses createdAt WIB time when transactionDate is date-only', () {
      final dateOnly = DateTime.parse('2026-12-08'); // 00:00:00
      final createdAtUtc = DateTime.utc(2026, 12, 8, 14, 22); // 21:22 WIB

      final formatted = DateFormatter.formatTransactionDateTime(
        dateOnly,
        createdAtUtc,
      );

      expect(formatted, '08 Des 2026, 21.22 WIB');
    });

    test('formatTransactionDateTime preserves custom transaction date with realtime createdAt WIB time', () {
      final customDate = DateTime.parse('2026-12-05'); // backdated
      final createdAtUtc = DateTime.utc(2026, 12, 8, 1, 30); // 08:30 WIB

      final formatted = DateFormatter.formatTransactionDateTime(
        customDate,
        createdAtUtc,
      );

      expect(formatted, '05 Des 2026, 08.30 WIB');
    });
  });
}
