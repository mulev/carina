// The types the store seam is written in. They are carina's own, so an app
// that implements `PurchaseStore` names nothing from a billing plugin.
import 'package:carina/monetization.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaProduct', () {
    test('keeps the store-formatted price and the raw amount apart', () {
      const product = CarinaProduct(
        id: 'unlock',
        title: 'Unlock',
        description: 'Everything, forever',
        price: '£2.99',
        rawPrice: 2.99,
        currencyCode: 'GBP',
      );

      expect(product.price, '£2.99');
      expect(product.rawPrice, 2.99);
      expect(product.currencyCode, 'GBP');
    });

    test(
      'carries the store currency symbol, and empty where none was given',
      () {
        const withSymbol = CarinaProduct(
          id: 'unlock',
          title: 'Unlock',
          description: 'Everything, forever',
          price: '£2.99',
          rawPrice: 2.99,
          currencyCode: 'GBP',
          currencySymbol: '£',
        );
        const without = CarinaProduct(
          id: 'unlock',
          title: 'Unlock',
          description: 'Everything, forever',
          price: '£2.99',
          rawPrice: 2.99,
          currencyCode: 'GBP',
        );

        expect(withSymbol.currencySymbol, '£');
        expect(without.currencySymbol, isEmpty);
      },
    );
  });

  group('CarinaPurchase', () {
    test('carries no error and nothing to acknowledge by default', () {
      const purchase = CarinaPurchase(
        purchaseId: 'purchase-1',
        productId: 'unlock',
        status: CarinaPurchaseStatus.purchased,
      );

      expect(purchase.error, isNull);
      expect(purchase.pendingCompletePurchase, isFalse);
    });

    test('a failed purchase carries the store error', () {
      const purchase = CarinaPurchase(
        purchaseId: 'purchase-1',
        productId: 'unlock',
        status: CarinaPurchaseStatus.error,
        error: CarinaStoreError(code: 'storekit_failed', message: 'no reply'),
      );

      expect(purchase.error?.code, 'storekit_failed');
      expect(purchase.error?.message, 'no reply');
    });
  });

  group('CarinaPurchaseStatus', () {
    test('covers the five store outcomes, in the order the store reports', () {
      // The switch in CarinaPurchaseService is exhaustive without a default,
      // so a sixth value is a compile error there rather than a silent drop.
      expect(CarinaPurchaseStatus.values, [
        CarinaPurchaseStatus.pending,
        CarinaPurchaseStatus.purchased,
        CarinaPurchaseStatus.restored,
        CarinaPurchaseStatus.error,
        CarinaPurchaseStatus.canceled,
      ]);
    });
  });

  group('CarinaProductQuery', () {
    test('an empty query has no products, no misses and no error', () {
      const query = CarinaProductQuery();

      expect(query.products, isEmpty);
      expect(query.notFoundIds, isEmpty);
      expect(query.error, isNull);
    });

    test('a query carries found products and missed ids side by side', () {
      const query = CarinaProductQuery(
        products: [
          CarinaProduct(
            id: 'unlock',
            title: 'Unlock',
            description: 'Everything, forever',
            price: r'$9.99',
            rawPrice: 9.99,
            currencyCode: 'USD',
          ),
        ],
        notFoundIds: ['subscription'],
      );

      expect(query.products.single.id, 'unlock');
      expect(query.notFoundIds, ['subscription']);
      expect(query.error, isNull);
    });
  });
}
