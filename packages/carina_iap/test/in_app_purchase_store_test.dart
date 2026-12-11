// The only place the plugin's value objects are turned into carina's own.
// The suite drives the real adapter through a fake platform, the way the
// plugin's own tests do.
import 'dart:async';

import 'package:carina/monetization.dart';
import 'package:carina_iap/carina_iap.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';

void main() {
  late _FakeStorePlatform platform;
  late InAppPurchaseStore store;

  PurchaseDetails pluginPurchase({
    String? purchaseID = 'purchase-1',
    String productID = 'unlock',
    PurchaseStatus status = PurchaseStatus.purchased,
    bool pendingComplete = false,
    IAPError? error,
  }) =>
      PurchaseDetails(
          purchaseID: purchaseID,
          productID: productID,
          verificationData: PurchaseVerificationData(
            localVerificationData: 'local',
            serverVerificationData: 'server',
            source: 'test',
          ),
          transactionDate: '2026-11-01',
          status: status,
        )
        ..pendingCompletePurchase = pendingComplete
        ..error = error;

  ProductDetails pluginProduct({String id = 'unlock'}) => ProductDetails(
    id: id,
    title: 'Unlock',
    description: 'Everything, forever',
    price: r'$9.99',
    rawPrice: 9.99,
    currencyCode: 'USD',
  );

  setUp(() {
    // Neither Android nor iOS, so reading `InAppPurchase.instance` registers
    // no real platform over the fake.
    debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
    platform = _FakeStorePlatform();
    InAppPurchasePlatform.instance = platform;
    store = InAppPurchaseStore();
  });

  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    await platform.dispose();
  });

  group('purchaseStream', () {
    test('maps every store outcome to its carina status', () async {
      final updates = store.purchaseStream.first;

      platform.emit([
        pluginPurchase(status: PurchaseStatus.pending),
        pluginPurchase(status: PurchaseStatus.purchased),
        pluginPurchase(status: PurchaseStatus.restored),
        pluginPurchase(status: PurchaseStatus.error),
        pluginPurchase(status: PurchaseStatus.canceled),
      ]);

      expect((await updates).map((p) => p.status), [
        CarinaPurchaseStatus.pending,
        CarinaPurchaseStatus.purchased,
        CarinaPurchaseStatus.restored,
        CarinaPurchaseStatus.error,
        CarinaPurchaseStatus.canceled,
      ]);
    });

    test('carries the ids and the acknowledgement flag across', () async {
      final updates = store.purchaseStream.first;

      platform.emit([pluginPurchase(pendingComplete: true)]);

      final purchase = (await updates).single;
      expect(purchase.purchaseId, 'purchase-1');
      expect(purchase.productId, 'unlock');
      expect(purchase.pendingCompletePurchase, isTrue);
    });

    test('maps a store error to a carina one, code and message', () async {
      final updates = store.purchaseStream.first;

      platform.emit([
        pluginPurchase(
          status: PurchaseStatus.error,
          error: IAPError(
            source: 'app_store',
            code: 'storekit_failed',
            message: 'StoreKit: Failed to get response from platform.',
          ),
        ),
      ]);

      final error = (await updates).single.error;
      expect(error?.code, 'storekit_failed');
      expect(error?.message, 'StoreKit: Failed to get response from platform.');
    });

    test('a purchase with no purchase id is keyed by its product id', () async {
      final updates = store.purchaseStream.first;

      platform.emit([pluginPurchase(purchaseID: null)]);

      expect((await updates).single.purchaseId, 'unlock');
    });
  });

  group('queryProducts', () {
    test('carries found products, missed ids and no error', () async {
      platform.response = ProductDetailsResponse(
        productDetails: [pluginProduct()],
        notFoundIDs: ['subscription'],
      );

      final query = await store.queryProducts({'unlock', 'subscription'});

      expect(query.products.single.id, 'unlock');
      expect(query.products.single.price, r'$9.99');
      expect(query.products.single.rawPrice, 9.99);
      expect(query.products.single.currencyCode, 'USD');
      expect(query.notFoundIds, ['subscription']);
      expect(query.error, isNull);
    });

    test('carries a refused query as a carina store error', () async {
      platform.response = ProductDetailsResponse(
        productDetails: [],
        notFoundIDs: [],
        error: IAPError(
          source: 'play_billing',
          code: 'billing_unavailable',
          message: 'Billing is unavailable.',
        ),
      );

      final query = await store.queryProducts({'unlock'});

      expect(query.error?.code, 'billing_unavailable');
      expect(query.error?.message, 'Billing is unavailable.');
    });
  });

  group('buy', () {
    test('hands the plugin the product the query returned', () async {
      platform.response = ProductDetailsResponse(
        productDetails: [pluginProduct()],
        notFoundIDs: [],
      );
      final query = await store.queryProducts({'unlock'});

      expect(await store.buy(query.products.single), isTrue);
      expect(platform.boughtParam?.productDetails.id, 'unlock');
    });

    test('declines a product the store never listed', () async {
      const unlisted = CarinaProduct(
        id: 'made_up',
        title: 'Made up',
        description: 'Never queried',
        price: r'$1.00',
        rawPrice: 1,
        currencyCode: 'USD',
      );

      expect(await store.buy(unlisted), isFalse);
      expect(platform.boughtParam, isNull);
    });
  });

  group('completePurchase', () {
    test('acknowledges with the plugin object behind the id', () async {
      final updates = store.purchaseStream.first;
      final details = pluginPurchase(pendingComplete: true);
      platform.emit([details]);

      await store.completePurchase((await updates).single);

      expect(platform.completed.single, same(details));
    });

    test('acknowledges a purchase that arrived with no purchase id', () async {
      final updates = store.purchaseStream.first;
      final details = pluginPurchase(purchaseID: null, pendingComplete: true);
      platform.emit([details]);

      await store.completePurchase((await updates).single);

      expect(platform.completed.single, same(details));
    });

    test('keeps the plugin object when the store call fails', () async {
      final updates = store.purchaseStream.first;
      final details = pluginPurchase(pendingComplete: true);
      platform.emit([details]);
      final purchase = (await updates).single;
      platform.completeError = StateError('billing client disconnected');

      await expectLater(store.completePurchase(purchase), throwsStateError);
      await store.completePurchase(purchase);

      expect(platform.completed.single, same(details));
    });

    test('holds nothing for a purchase the store wants no answer to', () async {
      final updates = store.purchaseStream.first;
      platform.emit([pluginPurchase(status: PurchaseStatus.canceled)]);

      await store.completePurchase((await updates).single);

      expect(platform.completed, isEmpty);
    });

    test('drops the product-id entry once the real id arrives', () async {
      final pending = store.purchaseStream.first;
      platform.emit([
        pluginPurchase(
          purchaseID: null,
          status: PurchaseStatus.pending,
          pendingComplete: true,
        ),
      ]);
      final byProductId = (await pending).single;
      final settled = store.purchaseStream.first;
      platform.emit([pluginPurchase(pendingComplete: true)]);
      await settled;

      await store.completePurchase(byProductId);

      expect(platform.completed, isEmpty);
    });

    test('ignores a purchase this adapter never mapped', () async {
      const foreign = CarinaPurchase(
        purchaseId: 'somebody-elses',
        productId: 'unlock',
        status: CarinaPurchaseStatus.purchased,
      );

      await store.completePurchase(foreign);

      expect(platform.completed, isEmpty);
    });
  });

  group('pass-through calls', () {
    test('isAvailable answers what the plugin answers', () async {
      platform.available = false;

      expect(await store.isAvailable(), isFalse);
    });

    test('restorePurchases reaches the plugin', () async {
      await store.restorePurchases();

      expect(platform.restoreCount, 1);
    });
  });
}

class _FakeStorePlatform extends InAppPurchasePlatform {
  final _updates = StreamController<List<PurchaseDetails>>.broadcast();

  ProductDetailsResponse response = ProductDetailsResponse(
    productDetails: [],
    notFoundIDs: [],
  );
  final List<PurchaseDetails> completed = [];

  /// Thrown by the next `completePurchase` call, then cleared — one failure,
  /// the way a dropped billing connection recovers on the retry.
  Object? completeError;
  PurchaseParam? boughtParam;
  int restoreCount = 0;
  bool available = true;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _updates.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<ProductDetailsResponse> queryProductDetails(
    Set<String> identifiers,
  ) async => response;

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    boughtParam = purchaseParam;
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async {
    final failure = completeError;
    if (failure != null) {
      completeError = null;
      throw failure;
    }
    completed.add(purchase);
  }

  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    restoreCount += 1;
  }

  void emit(List<PurchaseDetails> purchases) => _updates.add(purchases);

  Future<void> dispose() => _updates.close();
}
