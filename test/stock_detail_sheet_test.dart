import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/models/stock_summary.dart';
import 'package:spc_sosro/widgets/stock_detail_sheet.dart';

void main() {
  testWidgets('StockDetailSheet menampilkan foto, nama, kode, dan stok fisik', (
    tester,
  ) async {
    const item = StockSummary(
      productId: 'product-1',
      code: 'PRM-600',
      name: 'Prim-A 600ml',
      rowsPerPallet: 5,
      boxesPerRow: 10,
      boxesPerPallet: 50,
      minStockBoxes: 100,
      openingBoxes: 0,
      inBoxes: 1200,
      outBoxes: 0,
      stockBoxes: 1200,
      fullPallets: 24,
      looseRows: 0,
      looseBoxes: 0,
      isLowStock: false,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StockDetailSheet(
            items: [item],
            productImages: {},
            title: 'Stok Fisik Gudang',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stok Fisik Gudang'), findsOneWidget);
    expect(find.text('Prim-A 600ml'), findsOneWidget);
    expect(find.text('PRM-600'), findsOneWidget);
    expect(find.text('1.200 Dus'), findsOneWidget);
    expect(find.textContaining('24 palet utuh'), findsOneWidget);
  });

  testWidgets('StockDetailSheet menyaring produk lewat kolom pencarian', (
    tester,
  ) async {
    StockSummary buildItem({
      required String id,
      required String code,
      required String name,
    }) {
      return StockSummary(
        productId: id,
        code: code,
        name: name,
        rowsPerPallet: 5,
        boxesPerRow: 10,
        boxesPerPallet: 50,
        minStockBoxes: 100,
        openingBoxes: 0,
        inBoxes: 100,
        outBoxes: 0,
        stockBoxes: 100,
        fullPallets: 2,
        looseRows: 0,
        looseBoxes: 0,
        isLowStock: false,
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StockDetailSheet(
            items: [
              buildItem(id: '1', code: 'PRM-600', name: 'Prim-A 600ml'),
              buildItem(
                id: '2',
                code: 'TBS-250',
                name: 'Teh Botol Sosro 250ml',
              ),
              buildItem(id: '3', code: 'FT-350', name: 'Fruit Tea Apel 350ml'),
              buildItem(
                id: '4',
                code: 'TBS-350',
                name: 'Teh Botol Sosro 350ml',
              ),
            ],
            productImages: const {},
            title: 'Stok Fisik Gudang',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Prim-A 600ml'), findsOneWidget);
    expect(find.text('Fruit Tea Apel 350ml'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'fruit');
    await tester.pumpAndSettle();

    expect(find.text('Fruit Tea Apel 350ml'), findsOneWidget);
    expect(find.text('Prim-A 600ml'), findsNothing);
  });
}
