// New: the donor assembled its premium objects in `main()`, so nothing
// asserted the wiring. Here one factory turns a strategy into objects, and
// every branch of it is a case.
import 'package:carina/monetization.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'purchase_service_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(CarinaLogger.enableTestMode);

  late FakePurchaseStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = FakePurchaseStore()..products = [purchaseProduct()];
  });

  tearDown(() => store.dispose());

  Monetization build(
    MonetizationStrategy strategy, {
    CarinaEntitlement? entitlement,
  }) => Monetization.fromConfig(
    MonetizationConfig(strategy: strategy, productIds: const {testProductId}),
    entitlement: entitlement,
    store: store,
  );

  group('Monetization.fromConfig', () {
    test('charging nothing needs no store and no purchases', () {
      final monetization = build(MonetizationStrategy.none);

      expect(monetization.entitlement, isA<UnmeteredEntitlement>());
      expect(monetization.purchases, isNull);
    });

    test('a paid-upfront app is entitled with nothing to buy', () {
      final monetization = build(MonetizationStrategy.paidUpfront);

      expect(monetization.entitlement.isEntitled, isTrue);
      expect(monetization.purchases, isNull);
    });

    test('a strategy that sells needs a store, and says which package', () {
      expect(
        () => Monetization.fromConfig(
          const MonetizationConfig(
            strategy: MonetizationStrategy.lifetimeUnlock,
            productIds: {testProductId},
          ),
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            contains('carina_iap'),
          ),
        ),
      );
    });

    test('a lifetime unlock gets a stored entitlement and a service', () {
      final monetization = build(MonetizationStrategy.lifetimeUnlock);

      expect(monetization.entitlement, isA<StoredEntitlement>());
      expect(monetization.entitlement.isEntitled, isFalse);
      expect(monetization.purchases, isNotNull);
      monetization.dispose();
    });

    test('a subscription gets the same pair', () {
      final monetization = build(MonetizationStrategy.subscription);

      expect(monetization.entitlement, isA<StoredEntitlement>());
      expect(monetization.purchases, isNotNull);
      monetization.dispose();
    });

    test('an injected entitlement wins over the default', () {
      final injected = StoredEntitlement(
        rule: (entitlement, subject, quantity) => quantity < 2,
      );

      final monetization = build(
        MonetizationStrategy.lifetimeUnlock,
        entitlement: injected,
      );

      expect(monetization.entitlement, same(injected));
      expect(monetization.purchases, isNotNull);
      monetization.dispose();
    });

    test('an injected entitlement survives a free strategy', () {
      final injected = StoredEntitlement();

      final monetization = build(
        MonetizationStrategy.none,
        entitlement: injected,
      );

      expect(monetization.entitlement, same(injected));
      expect(monetization.purchases, isNull);
    });

    test('the service it built is the one that grants', () async {
      final monetization = build(MonetizationStrategy.lifetimeUnlock);
      await monetization.initialize();

      store.emitPurchased();
      await pumpEventQueue();

      expect(monetization.entitlement.isEntitled, isTrue);
      expect(monetization.purchases?.productDetails?.id, testProductId);
      monetization.dispose();
    });

    test('initialize loads what a previous launch persisted', () async {
      SharedPreferences.setMockInitialValues({'carina_entitled': true});
      final monetization = build(MonetizationStrategy.lifetimeUnlock);

      await monetization.initialize();

      expect(monetization.entitlement.isEntitled, isTrue);
      monetization.dispose();
    });
  });
}
