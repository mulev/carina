// Ported from fablum's `purchase_service_test.dart`, all 16 cases. The
// singleton and its `forTesting` factory are gone: the store, the entitlement
// and the config are constructor arguments, so a case that wanted a different
// restore timeout passes a different config instead of a different argument.
import 'package:carina/monetization.dart';
import 'package:carina/utils.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'purchase_service_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(CarinaLogger.enableTestMode);

  group('CarinaPurchaseService', () {
    late FakePurchaseStore store;
    late StoredEntitlement entitlement;
    late CarinaPurchaseService service;

    CarinaPurchaseService build({
      Duration restoreTimeout = const Duration(seconds: 3),
    }) => CarinaPurchaseService(
      store: store,
      entitlement: entitlement,
      config: MonetizationConfig(
        strategy: MonetizationStrategy.lifetimeUnlock,
        productIds: const {testProductId},
        restoreTimeout: restoreTimeout,
      ),
    );

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      store = FakePurchaseStore();
      entitlement = StoredEntitlement();
      service = build();
    });

    tearDown(() async {
      service.dispose();
      entitlement.dispose();
      await store.dispose();
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    });

    test('initialize succeeds when store is available', () async {
      store.products = [purchaseProduct()];

      await service.initialize();

      expect(service.isAvailable, isTrue);
      expect(service.productDetails?.id, testProductId);
      expect(store.queriedProductIds, {testProductId});
    });

    test('initialize handles store unavailable gracefully', () async {
      store.available = false;

      await service.initialize();

      expect(service.isAvailable, isFalse);
      expect(service.productDetails, isNull);
      expect(store.queriedProductIds, isEmpty);
    });

    test('initialize handles store errors without throwing', () async {
      store.availabilityError = Exception('plugin unavailable');

      await service.initialize();

      expect(service.isAvailable, isFalse);
      expect(service.productDetails, isNull);
      expect(service.state, PurchaseState.error);
    });

    test(
      'initialize sets error state when queryProductDetails returns platform '
      'error',
      () async {
        store.queryError = IAPError(
          source: 'app_store',
          code: 'storekit_failed',
          message: 'StoreKit: Failed to get response from platform.',
        );

        await service.initialize();

        expect(service.isAvailable, isFalse);
        expect(service.productDetails, isNull);
        expect(service.state, PurchaseState.error);
      },
    );

    test('purchase returns false when no product is loaded', () async {
      final purchased = await service.purchase();

      expect(purchased, isFalse);
      expect(store.buyCount, 0);
    });

    test('purchase calls buyNonConsumable with the loaded product', () async {
      store.products = [purchaseProduct()];
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      final purchased = await service.purchase();

      expect(purchased, isTrue);
      expect(store.buyCount, 1);
      expect(store.purchasedProductId, testProductId);
      expect(states, [PurchaseState.purchasing]);
      await subscription.cancel();
    });

    test('a successful purchase grants entitlement and completes it', () async {
      store.products = [purchaseProduct()];
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      store.emitPurchased();
      await pumpEventQueue();

      expect(entitlement.isEntitled, isTrue);
      expect(store.completedPurchases, hasLength(1));
      expect(states, [PurchaseState.purchased]);
      await subscription.cancel();
    });

    test('a failed purchase grants nothing', () async {
      store.products = [purchaseProduct()];
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      store.emitError();
      await pumpEventQueue();

      expect(entitlement.isEntitled, isFalse);
      expect(store.completedPurchases, isEmpty);
      expect(states, [PurchaseState.error]);
      await subscription.cancel();
    });

    test('a pending update reports purchasing', () async {
      store.products = [purchaseProduct()];
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      store.emitPending();
      await pumpEventQueue();

      expect(states, [PurchaseState.purchasing]);
      await subscription.cancel();
    });

    test('restorePurchases grants when a purchase is restored', () async {
      store
        ..products = [purchaseProduct()]
        ..onRestore = store.emitRestored;
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      final restored = await service.restorePurchases();
      await pumpEventQueue();

      expect(restored, isTrue);
      expect(entitlement.isEntitled, isTrue);
      expect(store.restoreCount, 1);
      expect(store.completedPurchases, hasLength(1));
      expect(states, [PurchaseState.restoring, PurchaseState.restored]);
      await subscription.cancel();
    });

    test('restorePurchases returns false when nothing is owned', () async {
      store.products = [purchaseProduct()];
      service = build(restoreTimeout: const Duration(milliseconds: 1));
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      final restored = await service.restorePurchases();
      await pumpEventQueue();

      expect(restored, isFalse);
      expect(entitlement.isEntitled, isFalse);
      expect(store.restoreCount, 1);
      expect(states, [PurchaseState.restoring, PurchaseState.idle]);
      await subscription.cancel();
    });

    test('purchase reports an error when buyNonConsumable throws', () async {
      store
        ..products = [purchaseProduct()]
        ..buyError = PlatformException(
          code: 'storekit2_failed_to_fetch_product',
          message: 'Storekit has failed to fetch this product.',
        );
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      final purchased = await service.purchase();
      await pumpEventQueue();

      expect(purchased, isFalse);
      expect(states, [PurchaseState.purchasing, PurchaseState.error]);
      await subscription.cancel();
    });

    test(
      'purchase leaves purchasing when the store declines to start',
      () async {
        // Regression: `false` means the billing sheet never opened, so no
        // purchase update is coming. The service used to sit in `purchasing`
        // for the rest of its life, with the paywall's buy button spinning.
        store
          ..products = [purchaseProduct()]
          ..buyLaunches = false;
        final states = <PurchaseState>[];
        final subscription = service.stateStream.listen(states.add);
        await service.initialize();

        final purchased = await service.purchase();
        await pumpEventQueue();

        expect(purchased, isFalse);
        expect(states, [PurchaseState.purchasing, PurchaseState.error]);
        await subscription.cancel();
      },
    );

    test('a canceled update with an empty productID resets to idle', () async {
      store.products = [purchaseProduct()];
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();
      await service.purchase();

      store.emitCanceled(productID: '');
      await pumpEventQueue();

      expect(states, [PurchaseState.purchasing, PurchaseState.idle]);
      await subscription.cancel();
    });

    test('an update for a foreign productID is ignored', () async {
      store.products = [purchaseProduct()];
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      store.emitCanceled(productID: 'someone_elses_product');
      await pumpEventQueue();

      expect(states, isEmpty);
      expect(entitlement.isEntitled, isFalse);
      await subscription.cancel();
    });

    test('restorePurchases reports an error when the store throws', () async {
      store
        ..products = [purchaseProduct()]
        ..restoreError = PlatformException(
          code: 'storekit_restore_failed',
          message: 'Restore failed.',
        );
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      final restored = await service.restorePurchases();
      await pumpEventQueue();

      expect(restored, isFalse);
      expect(states, [PurchaseState.restoring, PurchaseState.error]);
      await subscription.cancel();
    });

    test('a canceled update during a restore returns to idle', () async {
      store
        ..products = [purchaseProduct()]
        ..onRestore = store.emitCanceled;
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      final restored = await service.restorePurchases();
      await pumpEventQueue();

      expect(restored, isFalse);
      expect(entitlement.isEntitled, isFalse);
      expect(states, [PurchaseState.restoring, PurchaseState.idle]);
      await subscription.cancel();
    });

    test('a second restore tap waits on the first one', () async {
      store.products = [purchaseProduct()];
      await service.initialize();

      final first = service.restorePurchases();
      final second = service.restorePurchases();
      store.emitRestored();

      expect(await first, isTrue);
      expect(await second, isTrue);
      expect(store.restoreCount, 1);
    });

    test('a stream error resolves a restore without waiting it out', () async {
      store.products = [purchaseProduct()];
      service = build(restoreTimeout: const Duration(seconds: 30));
      final states = <PurchaseState>[];
      final subscription = service.stateStream.listen(states.add);
      await service.initialize();

      final restore = service.restorePurchases();
      await pumpEventQueue();
      store.emitStreamError();

      await expectLater(
        restore.timeout(const Duration(seconds: 2)),
        completion(isFalse),
      );
      await pumpEventQueue();

      expect(states, [PurchaseState.restoring, PurchaseState.error]);
      await subscription.cancel();
    });
  });
}
