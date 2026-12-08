import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/services/deleted_records_registry.dart';

void main() {
  group('DeletedRecordsRegistry fallback detection & filtering', () {
    test('shouldUseSoftDeleteFallback returns true for PGRST202, 42501, and 23503', () {
      expect(
        DeletedRecordsRegistry.shouldUseSoftDeleteFallback(
          'PostgrestException(message: Could not find the function public.admin_delete_transaction, code: PGRST202)',
        ),
        isTrue,
      );
      expect(
        DeletedRecordsRegistry.shouldUseSoftDeleteFallback(
          'UnknownException(42501): permission denied for table stock_transactions',
        ),
        isTrue,
      );
      expect(
        DeletedRecordsRegistry.shouldUseSoftDeleteFallback(
          'PostgrestException(code: 23503, message: violates foreign key constraint)',
        ),
        isTrue,
      );
    });

    test('shouldUseSoftDeleteFallback returns false for SPC02 / SPC04 auth rejections', () {
      expect(
        DeletedRecordsRegistry.shouldUseSoftDeleteFallback(
          'PostgrestException(code: SPC02, message: Akses ditolak: hanya admin aktif)',
        ),
        isFalse,
      );
      expect(
        DeletedRecordsRegistry.shouldUseSoftDeleteFallback(
          'PostgrestException(code: SPC04, message: Anda tidak dapat menghapus akun yang sedang digunakan)',
        ),
        isFalse,
      );
    });

    test('parseIdSet handles JSON string, list, and null cleanly', () {
      expect(DeletedRecordsRegistry.parseIdSet(null), isEmpty);
      expect(
        DeletedRecordsRegistry.parseIdSet('["tx-1", "tx-2"]'),
        {'tx-1', 'tx-2'},
      );
      expect(
        DeletedRecordsRegistry.parseIdSet(['p-1', 'p-2', '']),
        {'p-1', 'p-2'},
      );
    });

    test('filterOutDeleted excludes items whose IDs are in deletedIds', () {
      final items = [
        {'id': '1', 'name': 'A'},
        {'id': '2', 'name': 'B'},
        {'id': '3', 'name': 'C'},
      ];
      final filtered = DeletedRecordsRegistry.filterOutDeleted(
        items,
        {'2'},
        (item) => item['id']!,
      );
      expect(filtered.map((e) => e['id']).toList(), ['1', '3']);
    });
  });
}
