// New: the donor had one strategy and no name for it. Both getters are
// asserted for all four values, because the assembly branches on them.
import 'package:carina/monetization.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MonetizationStrategy', () {
    test('only the two store strategies need a store', () {
      expect(MonetizationStrategy.lifetimeUnlock.requiresStore, isTrue);
      expect(MonetizationStrategy.subscription.requiresStore, isTrue);
      expect(MonetizationStrategy.none.requiresStore, isFalse);
      expect(MonetizationStrategy.paidUpfront.requiresStore, isFalse);
    });

    test('only the two store strategies ask for a purchase', () {
      expect(MonetizationStrategy.none.entitledWithoutPurchase, isTrue);
      expect(MonetizationStrategy.paidUpfront.entitledWithoutPurchase, isTrue);
      expect(
        MonetizationStrategy.lifetimeUnlock.entitledWithoutPurchase,
        isFalse,
      );
      expect(
        MonetizationStrategy.subscription.entitledWithoutPurchase,
        isFalse,
      );
    });

    test('the default strategy charges nothing', () {
      expect(const MonetizationConfig().strategy, MonetizationStrategy.none);
    });
  });
}
