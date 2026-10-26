// New: the donor reached the loader only through `PurchaseService`. This is its
// own behaviour-level suite, which is what keeps it from being a satellite of
// the service.
import 'package:carina/monetization.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'purchase_service_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(CarinaLogger.enableTestMode);

  group('loadMonetizationProducts', () {
    late FakePurchaseStore store;
    late List<PurchaseState> states;

    Future<List<ProductDetails>> load({
      Set<String> productIds = const {testProductId},
    }) => loadMonetizationProducts(
      store: store,
      productIds: productIds,
      onStateChange: states.add,
    );

    setUp(() {
      store = FakePurchaseStore();
      states = [];
    });

    tearDown(() => store.dispose());

    test('an unavailable store loads nothing and reports idle', () async {
      store.available = false;

      expect(await load(), isEmpty);
      expect(states, [PurchaseState.idle]);
      expect(store.queriedProductIds, isEmpty);
    });

    test('an availability check that throws reports an error', () async {
      store.availabilityError = Exception('plugin unavailable');

      expect(await load(), isEmpty);
      expect(states, [PurchaseState.error]);
    });

    test('a platform error on the query reports an error', () async {
      store.queryError = IAPError(
        source: 'app_store',
        code: 'storekit_failed',
        message: 'StoreKit: Failed to get response from platform.',
      );

      expect(await load(), isEmpty);
      expect(states, [PurchaseState.error]);
    });

    test('an id the store does not return loads nothing', () async {
      store.products = [purchaseProduct(id: 'something_else')];

      expect(await load(), isEmpty);
      expect(states, isEmpty);
    });

    test('a found id loads its product', () async {
      store.products = [purchaseProduct()];

      final products = await load();

      expect(products.map((p) => p.id), [testProductId]);
      expect(states, isEmpty);
    });

    test('a two-id set loads both products', () async {
      store.products = [
        purchaseProduct(),
        purchaseProduct(id: testSubscriptionId, price: r'$1.99'),
      ];

      final products = await load(
        productIds: const {testProductId, testSubscriptionId},
      );

      expect(products.map((p) => p.id), [testProductId, testSubscriptionId]);
      expect(store.queriedProductIds, {testProductId, testSubscriptionId});
    });
  });
}
