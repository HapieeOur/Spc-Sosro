import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/models/dashboard_data.dart';
import 'package:spc_sosro/models/pallet_model.dart';
import 'package:spc_sosro/models/product.dart';
import 'package:spc_sosro/models/profile.dart';
import 'package:spc_sosro/models/stock_summary.dart';
import 'package:spc_sosro/models/warehouse_location.dart';
import 'package:spc_sosro/providers/auth_provider.dart';
import 'package:spc_sosro/providers/dashboard_provider.dart';
import 'package:spc_sosro/providers/location_provider.dart';
import 'package:spc_sosro/providers/pallet_provider.dart';
import 'package:spc_sosro/providers/products_provider.dart';
import 'package:spc_sosro/providers/transaction_form_provider.dart';
import 'package:spc_sosro/repositories/location_repository.dart';
import 'package:spc_sosro/repositories/pallet_repository.dart';
import 'package:spc_sosro/repositories/transaction_repository.dart';
import 'package:spc_sosro/screens/user/transaction_form_screen.dart';
import 'package:spc_sosro/screens/user/user_dashboard_screen.dart';
import 'package:spc_sosro/screens/user/user_shell.dart';

class _FakeLocationRepository extends LocationRepository {
  @override
  Future<List<WarehouseLocation>> getLocations() async {
    return [
      WarehouseLocation(
        id: 'loc-1',
        block: 'Blok A',
        rack: 'Rak 01',
        code: 'A-01',
        description: 'Zona Teh Botol',
        createdAt: DateTime(2026, 1, 1),
      ),
    ];
  }
}

class _FakePalletRepository extends PalletRepository {
  @override
  Future<List<PalletItem>> getPallets() async {
    return [
      PalletItem(
        id: 'plt-1',
        code: 'PLT-A01',
        block: 'Blok A',
        row: 'Baris 01',
        createdAt: DateTime(2026, 1, 1),
      ),
    ];
  }
}

class _FakeTransactionRepository extends TransactionRepository {
  List<Map<String, dynamic>>? lastSubmittedItems;

  @override
  Future<Map<String, dynamic>> createTransaction({
    required TransactionType type,
    String? note,
    required String clientRequestId,
    required List<Map<String, dynamic>> items,
    DateTime? transactionDate,
  }) async {
    lastSubmittedItems = items;
    return {'id': 'trx-1', 'transaction_no': 'TRX-001'};
  }
}

List<Product> _sampleProducts() => [
      Product(
        id: 'prod-1',
        code: 'TBS250',
        name: 'Teh Botol Sosro Kotak 250ml',
        rowsPerPallet: 5,
        boxesPerRow: 10,
        boxesPerPallet: 50,
        minStockBoxes: 20,
        isActive: true,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      ),
    ];

List<StockSummary> _sampleSummaries() => [
      const StockSummary(
        productId: 'prod-1',
        code: 'TBS250',
        name: 'Teh Botol Sosro Kotak 250ml',
        rowsPerPallet: 5,
        boxesPerRow: 10,
        boxesPerPallet: 50,
        minStockBoxes: 20,
        openingBoxes: 100,
        inBoxes: 0,
        outBoxes: 0,
        stockBoxes: 100,
        fullPallets: 2,
        looseRows: 0,
        looseBoxes: 0,
        isLowStock: false,
      ),
    ];

DashboardData _sampleDashboard() => DashboardData(
      todayInBoxes: 0,
      todayOutBoxes: 0,
      todayInPalletEquivalent: 0,
      todayOutPalletEquivalent: 0,
      stockByProduct: _sampleSummaries(),
      lowStock: const [],
      recentActivity: const [],
      sevenDayTrend: const [],
    );

Profile _sampleOperator() => Profile(
      id: 'op-1',
      email: 'op@sosro.com',
      fullName: 'Operator Uji',
      role: AppRole.operator,
      isActive: true,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

void main() {
  testWidgets('TransactionFormScreen renders stock-in form cleanly with real combinedWarehouseLocationsProvider', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeProductsProvider.overrideWith((ref) async => _sampleProducts()),
          stockSummaryProvider.overrideWith((ref) async => _sampleSummaries()),
          locationRepositoryProvider.overrideWithValue(_FakeLocationRepository()),
          palletRepositoryProvider.overrideWithValue(_FakePalletRepository()),
          transactionRepositoryProvider.overrideWithValue(_FakeTransactionRepository()),
          currentProfileProvider.overrideWithValue(_sampleOperator()),
        ],
        child: const MaterialApp(
          home: TransactionFormScreen(type: TransactionType.stockIn),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Catat Barang Masuk'), findsOneWidget);
    expect(find.text('Lembar Hitung Produk'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Navigating from UserDashboardScreen Barang Masuk button opens TransactionFormScreen cleanly', (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final router = GoRouter(
      initialLocation: '/user/dashboard',
      routes: [
        GoRoute(
          path: '/user/transaction/new',
          builder: (context, state) {
            final typeStr = state.uri.queryParameters['type'];
            final type = typeStr == 'out'
                ? TransactionType.stockOut
                : TransactionType.stockIn;
            return TransactionFormScreen(type: type);
          },
        ),
        ShellRoute(
          builder: (context, state, child) => UserShell(child: child),
          routes: [
            GoRoute(
              path: '/user/dashboard',
              builder: (context, state) => const UserDashboardScreen(),
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentProfileProvider.overrideWithValue(_sampleOperator()),
          dashboardProvider.overrideWith((ref) async => _sampleDashboard()),
          stockSummaryProvider.overrideWith((ref) async => _sampleSummaries()),
          activeProductsProvider.overrideWith((ref) async => _sampleProducts()),
          locationRepositoryProvider.overrideWithValue(_FakeLocationRepository()),
          palletRepositoryProvider.overrideWithValue(_FakePalletRepository()),
          transactionRepositoryProvider.overrideWithValue(_FakeTransactionRepository()),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Barang Masuk'), findsOneWidget);

    await tester.tap(find.text('Barang Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Catat Barang Masuk'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Preview sheet does not crash when an extra empty line exists', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeProductsProvider.overrideWith((ref) async => _sampleProducts()),
          stockSummaryProvider.overrideWith((ref) async => _sampleSummaries()),
          locationRepositoryProvider.overrideWithValue(_FakeLocationRepository()),
          palletRepositoryProvider.overrideWithValue(_FakePalletRepository()),
          transactionRepositoryProvider.overrideWithValue(_FakeTransactionRepository()),
          currentProfileProvider.overrideWithValue(_sampleOperator()),
        ],
        child: const MaterialApp(
          home: TransactionFormScreen(type: TransactionType.stockIn),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Select product on line 1
    await tester.tap(find.text('Ketuk untuk memilih produk...'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teh Botol Sosro Kotak 250ml'));
    await tester.pumpAndSettle();

    // Increment full pallet on line 1
    await tester.ensureVisible(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();

    // Add an extra empty line 2
    await tester.ensureVisible(find.text('Tambah Produk Lain (Maks. 5)'));
    await tester.tap(find.text('Tambah Produk Lain (Maks. 5)'));
    await tester.pumpAndSettle();

    // Tap preview button
    await tester.tap(find.text('Pratinjau & Simpan Barang Masuk'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('Susun Lepas is removed and Dus Lepas has no upper limit', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeProductsProvider.overrideWith((ref) async => _sampleProducts()),
          stockSummaryProvider.overrideWith((ref) async => _sampleSummaries()),
          locationRepositoryProvider.overrideWithValue(_FakeLocationRepository()),
          palletRepositoryProvider.overrideWithValue(_FakePalletRepository()),
          transactionRepositoryProvider.overrideWithValue(_FakeTransactionRepository()),
          currentProfileProvider.overrideWithValue(_sampleOperator()),
        ],
        child: const MaterialApp(
          home: TransactionFormScreen(type: TransactionType.stockIn),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Select product on line 1 (boxesPerRow = 10, boxesPerPallet = 50)
    await tester.tap(find.text('Ketuk untuk memilih produk...'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teh Botol Sosro Kotak 250ml'));
    await tester.pumpAndSettle();

    // Susun Lepas must not be shown
    expect(find.text('Susun Lepas'), findsNothing);
    expect(find.text('Palet Full'), findsOneWidget);
    expect(find.text('Dus Lepas'), findsOneWidget);

    // Enter 250 in Dus Lepas (2nd TextField in the stepper row) — must NOT clamp to 9
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(1), '250');
    await tester.pumpAndSettle();

    expect(find.text('(0 × 50) + 250 = 250 Dus'), findsOneWidget);
  });

  test('TransactionFormNotifier normalizes unlimited looseBoxes on submit', () async {
    final repo = _FakeTransactionRepository();
    final notifier = TransactionFormNotifier(repo, TransactionType.stockIn);
    final product = _sampleProducts().first; // 5 rows x 10 boxes = 50 boxes/pallet

    notifier.updateProduct(0, product);
    notifier.updateFullPallets(0, 1);
    notifier.updateLooseBoxes(0, 75); // total = 125 dus

    final ok = await notifier.submit();
    expect(ok, isTrue);
    expect(repo.lastSubmittedItems, isNotNull);
    expect(repo.lastSubmittedItems!.first['full_pallets'], 2);
    expect(repo.lastSubmittedItems!.first['loose_rows'], 2);
    expect(repo.lastSubmittedItems!.first['loose_boxes'], 5);
  });
}
