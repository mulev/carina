import 'package:in_app_purchase/in_app_purchase.dart';

import 'purchase_store.dart';
import 'purchase_types.dart';

/// [PurchaseStore] over the real `in_app_purchase` plugin.
///
/// The only file in carina that names the plugin. Everything it hands back is
/// carina's own type, and the plugin objects those types were made from stay
/// here: [buy] and [completePurchase] need the store's own object, so the
/// adapter keeps the two it has seen behind the ids it published.
class InAppPurchaseStore implements PurchaseStore {
  final InAppPurchase _iap = InAppPurchase.instance;

  /// The plugin object behind each [CarinaPurchase.purchaseId] seen so far,
  /// dropped once the purchase is acknowledged.
  final Map<String, PurchaseDetails> _pending = {};

  /// The plugin object behind each [CarinaProduct.id] the store returned.
  final Map<String, ProductDetails> _products = {};

  @override
  Stream<List<CarinaPurchase>> get purchaseStream =>
      _iap.purchaseStream.map((updates) => updates.map(_toCarina).toList());

  @override
  Future<bool> isAvailable() => _iap.isAvailable();

  @override
  Future<CarinaProductQuery> queryProducts(Set<String> identifiers) async {
    final response = await _iap.queryProductDetails(identifiers);
    for (final product in response.productDetails) {
      _products[product.id] = product;
    }
    return CarinaProductQuery(
      products: response.productDetails.map(_toCarinaProduct).toList(),
      notFoundIds: response.notFoundIDs,
      error: _toCarinaError(response.error),
    );
  }

  @override
  Future<bool> buy(CarinaProduct product) async {
    final details = _products[product.id];
    // A product no query returned is one this store cannot sell: the plugin
    // buys a `ProductDetails` it issued itself, not an id.
    if (details == null) return false;
    return _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: details),
    );
  }

  @override
  Future<void> restorePurchases() => _iap.restorePurchases();

  @override
  Future<void> completePurchase(CarinaPurchase purchase) async {
    final details = _pending.remove(purchase.purchaseId);
    if (details != null) await _iap.completePurchase(details);
  }

  CarinaPurchase _toCarina(PurchaseDetails details) {
    // `purchaseID` is null for some Android pending purchases, hence the
    // fallback: one product has at most one live purchase, so the product id
    // is still unique among the entries held here.
    final id = details.purchaseID ?? details.productID;
    _pending[id] = details;
    return CarinaPurchase(
      purchaseId: id,
      productId: details.productID,
      status: switch (details.status) {
        PurchaseStatus.pending => CarinaPurchaseStatus.pending,
        PurchaseStatus.purchased => CarinaPurchaseStatus.purchased,
        PurchaseStatus.restored => CarinaPurchaseStatus.restored,
        PurchaseStatus.error => CarinaPurchaseStatus.error,
        PurchaseStatus.canceled => CarinaPurchaseStatus.canceled,
      },
      error: _toCarinaError(details.error),
      pendingCompletePurchase: details.pendingCompletePurchase,
    );
  }

  CarinaProduct _toCarinaProduct(ProductDetails details) => CarinaProduct(
    id: details.id,
    title: details.title,
    description: details.description,
    price: details.price,
    rawPrice: details.rawPrice,
    currencyCode: details.currencyCode,
  );

  CarinaStoreError? _toCarinaError(IAPError? error) => error == null
      ? null
      : CarinaStoreError(code: error.code, message: error.message);
}
