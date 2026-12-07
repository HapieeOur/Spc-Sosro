import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/models/product.dart';
import 'package:spc_sosro/repositories/product_repository.dart';

void main() {
  group('ProductRepository image mutation & fallback', () {
    test('applyImageMutation sets both productId and code when imageUrl provided', () {
      final initial = <String, String>{};
      final updated = ProductRepository.applyImageMutation(
        initial,
        productId: 'p-1',
        code: 'TBS-250',
        imageUrl: 'data:image/jpeg;base64,abc',
      );

      expect(updated['p-1'], 'data:image/jpeg;base64,abc');
      expect(updated['TBS-250'], 'data:image/jpeg;base64,abc');
    });

    test('applyImageMutation removes both productId and code when imageUrl is null or empty', () {
      final initial = <String, String>{
        'p-1': 'data:image/jpeg;base64,old',
        'TBS-250': 'data:image/jpeg;base64,old',
        'p-2': 'https://example.com/other.png',
      };

      final updated = ProductRepository.applyImageMutation(
        initial,
        productId: 'p-1',
        code: 'TBS-250',
        imageUrl: null,
      );

      expect(updated.containsKey('p-1'), isFalse);
      expect(updated.containsKey('TBS-250'), isFalse);
      expect(updated['p-2'], 'https://example.com/other.png');
    });

    test('resolveImageForProduct ignores empty string and resolves from map by id or code', () {
      final product = Product(
        id: 'p-1',
        code: 'TBS-250',
        name: 'Teh Botol Sosro',
        rowsPerPallet: 7,
        boxesPerRow: 10,
        boxesPerPallet: 70,
        minStockBoxes: 20,
        isActive: true,
        imageUrl: '',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      final resolved = ProductRepository.resolveImageForProduct(
        product,
        {'TBS-250': 'https://cdn.test/tbs.jpg'},
      );
      expect(resolved.imageUrl, 'https://cdn.test/tbs.jpg');
    });
  });
}
