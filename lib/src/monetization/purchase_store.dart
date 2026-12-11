import 'purchase_types.dart';

/// The store calls this facet makes, behind an interface a test can fake.
///
/// Six methods, written in carina's own types: an app implementing this seam
/// names nothing from a billing plugin, and carina's core links none. The real
/// store arrives as an adapter — `InAppPurchaseStore` from `carina_iap` for
/// the Apple and Google stores — and an app on a store carina has never heard
/// of writes its own.
abstract interface class PurchaseStore {
  /// Updates the store pushes: purchases, restores, failures.
  Stream<List<CarinaPurchase>> get purchaseStream;

  /// Whether the store is reachable at all.
  Future<bool> isAvailable();

  /// What the store sells under [identifiers], as far as it knows them.
  Future<CarinaProductQuery> queryProducts(Set<String> identifiers);

  /// Starts a purchase of [product], answering whether the store accepted the
  /// request. Auto-renewing subscriptions go through here too.
  Future<bool> buy(CarinaProduct product);

  /// Asks the store for everything this account already owns.
  Future<void> restorePurchases();

  /// Acknowledges a delivered purchase, which the stores require.
  Future<void> completePurchase(CarinaPurchase purchase);
}
