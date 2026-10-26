import 'package:in_app_purchase/in_app_purchase.dart';

/// The store calls this facet makes, behind an interface a test can fake.
///
/// Five methods, each a straight pass to `in_app_purchase`. The seam exists so
/// a suite can drive a purchase without a device, a sandbox account or a
/// network — and so an app on a store carina has never heard of can implement
/// it instead.
abstract interface class PurchaseStore {
  /// Updates the platform pushes: purchases, restores, failures.
  Stream<List<PurchaseDetails>> get purchaseStream;

  /// Whether the store is reachable at all.
  Future<bool> isAvailable();

  /// Details for [identifiers], as far as the store knows them.
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers);

  /// Starts a purchase. Auto-renewing subscriptions go through here too —
  /// `in_app_purchase` routes them the same way.
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam});

  /// Asks the store for everything this account already owns.
  Future<void> restorePurchases();

  /// Acknowledges a delivered purchase, which the stores require.
  Future<void> completePurchase(PurchaseDetails purchase);
}

/// [PurchaseStore] over the real `in_app_purchase` plugin.
class InAppPurchaseStore implements PurchaseStore {
  final InAppPurchase _iap = InAppPurchase.instance;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _iap.purchaseStream;

  @override
  Future<bool> isAvailable() => _iap.isAvailable();

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) =>
      _iap.queryProductDetails(identifiers);

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) =>
      _iap.buyNonConsumable(purchaseParam: purchaseParam);

  @override
  Future<void> restorePurchases() => _iap.restorePurchases();

  @override
  Future<void> completePurchase(PurchaseDetails purchase) =>
      _iap.completePurchase(purchase);
}
