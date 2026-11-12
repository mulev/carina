import 'package:carina/monetization.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// [PurchaseStore] over the real `in_app_purchase` plugin.
///
/// The whole of this package. Everything it hands back is carina's own type,
/// and the plugin objects those types were made from stay here: [buy] and
/// [completePurchase] need the store's own object, so the adapter keeps the
/// two it has seen behind the ids it published.
class InAppPurchaseStore implements PurchaseStore {
  /// `late` on purpose. Reading `InAppPurchase.instance` registers the
  /// platform implementation, which opens a billing connection over a
  /// platform channel — work a constructor has no business doing, and work
  /// that throws outside a running app. An app composes its `CarinaConfig`,
  /// store included, at the top level, so constructing this adapter has to
  /// stay free for that config to be buildable in a test.
  late final InAppPurchase _iap = InAppPurchase.instance;

  /// The plugin object behind each [CarinaPurchase.purchaseId] the store
  /// still wants acknowledged, dropped once the acknowledgement has gone
  /// through.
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
    final details = _pending[purchase.purchaseId];
    if (details == null) return;
    await _iap.completePurchase(details);
    // Dropped only once the store has taken it. Removing first would make a
    // failed acknowledgement — a disconnected billing client, a dead platform
    // channel — unretryable for the rest of the session.
    _pending.remove(purchase.purchaseId);
  }

  CarinaPurchase _toCarina(PurchaseDetails details) {
    // `purchaseID` is null for some Android pending purchases, hence the
    // fallback: one product has at most one live purchase, so the product id
    // is still unique among the entries held here.
    final id = details.purchaseID ?? details.productID;
    // Only a purchase the store still wants acknowledged is worth keeping,
    // and that is the only case `completePurchase` is ever called for. Errors,
    // cancellations, purchases already acknowledged and products this app
    // never configured are dropped as they arrive, so the map stays the size
    // of the acknowledgements outstanding rather than of the session.
    if (details.pendingCompletePurchase) {
      _pending[id] = details;
    } else {
      _pending.remove(id);
    }
    // A pending update that arrived with no purchase id was filed under the
    // product id; the real id supersedes that entry rather than joining it.
    if (id != details.productID) _pending.remove(details.productID);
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
    currencySymbol: details.currencySymbol,
  );

  CarinaStoreError? _toCarinaError(IAPError? error) => error == null
      ? null
      : CarinaStoreError(code: error.code, message: error.message);
}
