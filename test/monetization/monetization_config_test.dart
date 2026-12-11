// New: the donor's `PremiumDebugConfig` had no test of its own — it was read
// through the singleton that held it. Here it is a value type, so it is
// asserted as one.
import 'package:carina/monetization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MonetizationConfig', () {
    test('ships no product, no price and no forced outcome', () {
      const config = MonetizationConfig();

      expect(config.productIds, isEmpty);
      expect(config.paywallFeatures, isEmpty);
      expect(config.productIdOverride, isNull);
      expect(config.productPriceOverride, isNull);
      expect(config.storeAvailableOverride, isNull);
      expect(config.productPriceFallback, isNull);
      expect(config.productTitleFallback, isNull);
      expect(config.productDescriptionFallback, isNull);
      expect(config.entitlementOverride, isNull);
      expect(config.purchaseOutcome, ForcedPurchaseOutcome.real);
      expect(config.restoreOutcome, ForcedRestoreOutcome.real);
      expect(config.restoreTimeout, const Duration(seconds: 3));
    });

    test('resolvedProductIds is what the app configured', () {
      const config = MonetizationConfig(productIds: {'app.unlock'});

      expect(config.resolvedProductIds, {'app.unlock'});
    });

    test('an id override replaces the whole set', () {
      const config = MonetizationConfig(
        productIds: {'app.unlock', 'app.subscription'},
        productIdOverride: 'app.sandbox',
      );

      expect(config.resolvedProductIds, {'app.sandbox'});
    });

    test('copyWith replaces one field and keeps the rest', () {
      const config = MonetizationConfig(
        strategy: MonetizationStrategy.lifetimeUnlock,
        productIds: {'app.unlock'},
        paywallFeatures: [
          PaywallFeature(icon: Icons.star, label: 'Everything'),
        ],
      );

      final forced = config.copyWith(
        purchaseOutcome: ForcedPurchaseOutcome.success,
      );

      expect(forced.purchaseOutcome, ForcedPurchaseOutcome.success);
      expect(forced.strategy, MonetizationStrategy.lifetimeUnlock);
      expect(forced.productIds, {'app.unlock'});
      expect(forced.paywallFeatures.single.label, 'Everything');
    });

    test('copyWith keeps the overrides it was not given', () {
      const config = MonetizationConfig(
        strategy: MonetizationStrategy.lifetimeUnlock,
        productIds: {'app.unlock'},
        storeAvailableOverride: false,
        productIdOverride: 'app.sandbox',
        productPriceOverride: r'$0.99',
        entitlementOverride: true,
        purchaseOutcome: ForcedPurchaseOutcome.success,
        restoreOutcome: ForcedRestoreOutcome.restored,
        productPriceFallback: r'$9.99',
        productTitleFallback: 'Declared unlock',
        productDescriptionFallback: 'Declared description',
      );

      final copy = config.copyWith(restoreTimeout: Duration.zero);

      expect(copy.restoreTimeout, Duration.zero);
      expect(copy.storeAvailableOverride, isFalse);
      expect(copy.productIdOverride, 'app.sandbox');
      expect(copy.productPriceOverride, r'$0.99');
      expect(copy.entitlementOverride, isTrue);
      expect(copy.purchaseOutcome, ForcedPurchaseOutcome.success);
      expect(copy.restoreOutcome, ForcedRestoreOutcome.restored);
      expect(copy.productPriceFallback, r'$9.99');
      expect(copy.productTitleFallback, 'Declared unlock');
      expect(copy.productDescriptionFallback, 'Declared description');
      expect(copy.resolvedProductIds, {'app.sandbox'});
    });
  });
}
