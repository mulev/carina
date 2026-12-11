// Ported from fablum's `purchase_service_debug_overrides_test.dart`, all 10
// cases. The donor set them on a mutable debug singleton; carina reads them off
// the `MonetizationConfig` the service was built with, which is what removes
// every `kDebugMode` branch from the facet.
import 'package:carina/monetization.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'purchase_service_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(CarinaLogger.enableTestMode);

  group('CarinaPurchaseService config overrides', () {
    late FakePurchaseStore store;
    late StoredEntitlement entitlement;

    Future<CarinaPurchaseService> build(MonetizationConfig config) async {
      final service = CarinaPurchaseService(
        store: store,
        entitlement: entitlement,
        config: config,
      );
      await service.initialize();
      return service;
    }

    /// The same service over a store that answers nothing.
    Future<CarinaPurchaseService> buildOverEmptyStore(
      MonetizationConfig config,
    ) async {
      store.products = const [];
      return build(config);
    }

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      store = FakePurchaseStore()..products = [purchaseProduct()];
      entitlement = StoredEntitlement();
    });

    tearDown(() async {
      entitlement.dispose();
      await store.dispose();
    });

    test('a forced-unavailable store reports isAvailable false', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {testProductId},
          storeAvailableOverride: false,
        ),
      );

      expect(service.isAvailable, isFalse);
      service.dispose();
    });

    test('a forced-available store needs no loaded product', () async {
      final emptyStore = FakePurchaseStore();
      final service = CarinaPurchaseService(
        store: emptyStore,
        entitlement: entitlement,
        config: const MonetizationConfig(
          productIds: {testProductId},
          storeAvailableOverride: true,
        ),
      );

      expect(service.isAvailable, isTrue);
      service.dispose();
      await emptyStore.dispose();
    });

    test('a forced price appears in productDetails', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {testProductId},
          storeAvailableOverride: true,
          productPriceOverride: r'$19.99',
        ),
      );

      expect(service.productDetails?.price, r'$19.99');
      service.dispose();
    });

    test('a forced-unavailable store has no productDetails', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {testProductId},
          storeAvailableOverride: false,
        ),
      );

      expect(service.productDetails, isNull);
      service.dispose();
    });

    test('a forced id is the one queried and the one shown', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {'configured_id'},
          productIdOverride: testProductId,
        ),
      );

      expect(store.queriedProductIds, {testProductId});
      expect(service.productDetails?.id, testProductId);
      service.dispose();
    });

    test('a forced purchase success grants without the store', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {testProductId},
          purchaseOutcome: ForcedPurchaseOutcome.success,
        ),
      );
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);

      await service.purchase();
      await pumpEventQueue();

      expect(entitlement.isEntitled, isTrue);
      expect(states, contains(PurchaseState.purchased));
      expect(store.buyCount, 0);
      await subscription.cancel();
      service.dispose();
    });

    test('a forced purchase error reports error without the store', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {testProductId},
          purchaseOutcome: ForcedPurchaseOutcome.error,
        ),
      );
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);

      await service.purchase();
      await pumpEventQueue();

      expect(entitlement.isEntitled, isFalse);
      expect(states, contains(PurchaseState.error));
      expect(store.buyCount, 0);
      await subscription.cancel();
      service.dispose();
    });

    test('a forced purchase cancel returns to idle', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {testProductId},
          purchaseOutcome: ForcedPurchaseOutcome.canceled,
        ),
      );
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);

      await service.purchase();
      await pumpEventQueue();

      expect(states, contains(PurchaseState.idle));
      expect(store.buyCount, 0);
      await subscription.cancel();
      service.dispose();
    });

    test('a forced restore success grants without the store', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {testProductId},
          restoreOutcome: ForcedRestoreOutcome.restored,
        ),
      );
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);

      final result = await service.restorePurchases();
      await pumpEventQueue();

      expect(result, isTrue);
      expect(entitlement.isEntitled, isTrue);
      expect(states, contains(PurchaseState.restored));
      expect(store.restoreCount, 0);
      await subscription.cancel();
      service.dispose();
    });

    test('a forced not-found restore grants nothing', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {testProductId},
          restoreOutcome: ForcedRestoreOutcome.notFound,
        ),
      );
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);

      final result = await service.restorePurchases();
      await pumpEventQueue();

      expect(result, isFalse);
      expect(entitlement.isEntitled, isFalse);
      expect(states, contains(PurchaseState.idle));
      expect(store.restoreCount, 0);
      await subscription.cancel();
      service.dispose();
    });

    test('the real outcome falls through to the store', () async {
      final service = await build(
        const MonetizationConfig(productIds: {testProductId}),
      );
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);

      await service.purchase();
      await pumpEventQueue();

      expect(store.buyCount, 1);
      await subscription.cancel();
      service.dispose();
    });

    test(
      'a forced product carries the configured name and description',
      () async {
        final emptyStore = FakePurchaseStore();
        final service = CarinaPurchaseService(
          store: emptyStore,
          entitlement: entitlement,
          config: const MonetizationConfig(
            productIds: {testProductId},
            storeAvailableOverride: true,
            productTitleOverride: 'Lifetime unlock',
            productDescriptionOverride: 'Everything, forever',
            productPriceOverride: r'$9.99',
          ),
        );
        await service.initialize();

        expect(service.productDetails?.title, 'Lifetime unlock');
        expect(service.productDetails?.description, 'Everything, forever');
        service.dispose();
        await emptyStore.dispose();
      },
    );

    test('a forced product without the two overrides stays empty', () async {
      final emptyStore = FakePurchaseStore();
      final service = CarinaPurchaseService(
        store: emptyStore,
        entitlement: entitlement,
        config: const MonetizationConfig(
          productIds: {testProductId},
          storeAvailableOverride: true,
        ),
      );
      await service.initialize();

      expect(service.productDetails?.title, isEmpty);
      expect(service.productDetails?.description, isEmpty);
      service.dispose();
      await emptyStore.dispose();
    });

    test('a forced product shows the price the store answered', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {testProductId},
          storeAvailableOverride: true,
          productPriceFallback: r'$1.00',
          productTitleFallback: 'Declared unlock',
          productDescriptionFallback: 'Declared description',
        ),
      );

      expect(service.productDetails?.price, r'$9.99');
      expect(service.productDetails?.title, 'Test unlock');
      expect(service.productDetails?.description, 'Everything, forever');
      service.dispose();
    });

    test(
      'a forced product over an empty store shows the declared one',
      () async {
        final emptyStore = FakePurchaseStore();
        final service = CarinaPurchaseService(
          store: emptyStore,
          entitlement: entitlement,
          config: const MonetizationConfig(
            productIds: {testProductId},
            storeAvailableOverride: true,
            productPriceFallback: r'$1.00',
            productTitleFallback: 'Declared unlock',
            productDescriptionFallback: 'Declared description',
          ),
        );
        await service.initialize();

        expect(service.productDetails?.price, r'$1.00');
        expect(service.productDetails?.title, 'Declared unlock');
        expect(service.productDetails?.description, 'Declared description');
        service.dispose();
        await emptyStore.dispose();
      },
    );

    test(
      'a declared price needs no override to reach an empty store',
      () async {
        final service = await buildOverEmptyStore(
          const MonetizationConfig(
            productIds: {testProductId},
            productPriceFallback: r'$1.00',
          ),
        );

        expect(service.productDetails?.price, r'$1.00');
        service.dispose();
      },
    );

    test('a declared name needs no override to reach an empty store', () async {
      final service = await buildOverEmptyStore(
        const MonetizationConfig(
          productIds: {testProductId},
          productTitleFallback: 'Declared unlock',
        ),
      );

      expect(service.productDetails?.title, 'Declared unlock');
      service.dispose();
    });

    test(
      'a declared description needs no override to reach an empty store',
      () async {
        final service = await buildOverEmptyStore(
          const MonetizationConfig(
            productIds: {testProductId},
            productDescriptionFallback: 'Declared description',
          ),
        );

        expect(service.productDetails?.description, 'Declared description');
        service.dispose();
      },
    );

    test(
      'a name override alone replaces the name the store answered',
      () async {
        final service = await build(
          const MonetizationConfig(
            productIds: {testProductId},
            productTitleOverride: 'Lifetime unlock',
          ),
        );

        expect(service.productDetails?.title, 'Lifetime unlock');
        expect(service.productDetails?.price, r'$9.99');
        service.dispose();
      },
    );

    test(
      'a description override alone replaces the one the store answered',
      () async {
        final service = await build(
          const MonetizationConfig(
            productIds: {testProductId},
            productDescriptionOverride: 'Everything, and then some',
          ),
        );

        expect(
          service.productDetails?.description,
          'Everything, and then some',
        );
        expect(service.productDetails?.price, r'$9.99');
        service.dispose();
      },
    );

    test(
      'a declared product never outranks the one the store answered',
      () async {
        final service = await build(
          const MonetizationConfig(
            productIds: {testProductId},
            productPriceFallback: r'$1.00',
            productTitleFallback: 'Declared unlock',
            productDescriptionFallback: 'Declared description',
          ),
        );

        expect(service.productDetails?.price, r'$9.99');
        expect(service.productDetails?.title, 'Test unlock');
        expect(service.productDetails?.description, 'Everything, forever');
        service.dispose();
      },
    );

    test('a forced-unavailable store ignores what the app declared', () async {
      final service = await build(
        const MonetizationConfig(
          productIds: {testProductId},
          storeAvailableOverride: false,
          productPriceFallback: r'$1.00',
          productTitleFallback: 'Declared unlock',
          productDescriptionFallback: 'Declared description',
        ),
      );

      expect(service.productDetails, isNull);
      service.dispose();
    });

    test(
      'a forced price alone replaces the price the store answered',
      () async {
        final service = await build(
          const MonetizationConfig(
            productIds: {testProductId},
            productPriceOverride: r'$19.99',
          ),
        );

        expect(service.productDetails?.price, r'$19.99');
        service.dispose();
      },
    );

    test('a forced id alone is shown over an empty store', () async {
      final service = await buildOverEmptyStore(
        const MonetizationConfig(
          productIds: {'configured_id'},
          productIdOverride: testProductId,
        ),
      );

      expect(service.productDetails?.id, testProductId);
      expect(service.productDetails?.price, isEmpty);
      service.dispose();
    });

    test(
      'a per-call restore timeout is used instead of the config one',
      () async {
        final service = await build(
          const MonetizationConfig(
            productIds: {testProductId},
            restoreTimeout: Duration(seconds: 30),
          ),
        );
        final states = <PurchaseState>[];
        final subscription = service.stateStream.listen(states.add);

        final restored = await service
            .restorePurchases(restoreTimeout: const Duration(milliseconds: 1))
            .timeout(const Duration(seconds: 2));
        await pumpEventQueue();

        expect(restored, isFalse);
        expect(states, [PurchaseState.restoring, PurchaseState.idle]);
        await subscription.cancel();
        service.dispose();
      },
    );
  });
}
