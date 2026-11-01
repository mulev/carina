// Ported from fablum's `purchase_service_test_harness.dart`. The one change is
// the product id: the donor read `PurchaseService.productId`, a constant carina
// refuses to ship, so the suites name their own.
import 'dart:async';

import 'package:carina/monetization.dart';

/// The product the suites configure. An app's real id never reaches carina.
const testProductId = 'test_unlock';

/// A second id, for the cases that drive a product *set*.
const testSubscriptionId = 'test_subscription';

/// A loaded store product, priced so an assertion can look for the price.
CarinaProduct purchaseProduct({
  String id = testProductId,
  String price = r'$9.99',
}) => CarinaProduct(
  id: id,
  title: 'Test unlock',
  description: 'Everything, forever',
  price: price,
  rawPrice: 9.99,
  currencyCode: 'USD',
);

/// A [PurchaseStore] whose every answer the test sets, and whose purchase
/// stream the test emits into.
class FakePurchaseStore implements PurchaseStore {
  final _controller = StreamController<List<CarinaPurchase>>.broadcast();

  /// What [isAvailable] answers.
  bool available = true;

  /// Thrown by [isAvailable] when set.
  Object? availabilityError;

  /// What [queryProducts] returns.
  List<CarinaProduct> products = [];

  /// Carried in the query response when set.
  CarinaStoreError? queryError;

  /// The ids the service last asked for.
  Set<String> queriedProductIds = {};

  /// The id of the product [buy] was last called with.
  String? purchasedProductId;

  /// How many purchases were started.
  int buyCount = 0;

  /// How many restores were started.
  int restoreCount = 0;

  /// The purchases the service acknowledged.
  List<CarinaPurchase> completedPurchases = [];

  /// Run inside [restorePurchases], for emitting the restore's own updates.
  void Function()? onRestore;

  /// Thrown by [buy] when set.
  Object? buyError;

  /// What [buy] answers: false is a store that declined to open the billing
  /// sheet, so no purchase update will ever follow.
  bool buyLaunches = true;

  /// Thrown by [restorePurchases] when set.
  Object? restoreError;

  @override
  Stream<List<CarinaPurchase>> get purchaseStream => _controller.stream;

  @override
  Future<bool> isAvailable() async {
    final error = availabilityError;
    if (error != null) throw error;
    return available;
  }

  @override
  Future<CarinaProductQuery> queryProducts(Set<String> identifiers) async {
    queriedProductIds = identifiers;
    return CarinaProductQuery(
      products: products,
      notFoundIds: identifiers
          .where((id) => products.every((p) => p.id != id))
          .toList(),
      error: queryError,
    );
  }

  @override
  Future<bool> buy(CarinaProduct product) async {
    final error = buyError;
    if (error != null) throw error;
    buyCount += 1;
    purchasedProductId = product.id;
    return buyLaunches;
  }

  @override
  Future<void> restorePurchases() async {
    final error = restoreError;
    if (error != null) throw error;
    restoreCount += 1;
    onRestore?.call();
  }

  @override
  Future<void> completePurchase(CarinaPurchase purchase) async {
    completedPurchases.add(purchase);
  }

  /// Emits a purchased update for [productID].
  void emitPurchased({bool pendingComplete = true}) =>
      _emit(CarinaPurchaseStatus.purchased, pendingComplete: pendingComplete);

  /// Emits a restored update.
  void emitRestored({bool pendingComplete = true}) =>
      _emit(CarinaPurchaseStatus.restored, pendingComplete: pendingComplete);

  /// Emits a failed update.
  void emitError() => _emit(CarinaPurchaseStatus.error);

  /// Emits a canceled update, optionally under a foreign [productID].
  void emitCanceled({String? productID}) =>
      _emit(CarinaPurchaseStatus.canceled, productID: productID);

  /// Emits a pending update.
  void emitPending() => _emit(CarinaPurchaseStatus.pending);

  /// Errors the purchase stream itself, the way a platform channel failure
  /// arrives: no update at all, straight to the subscription's `onError`.
  void emitStreamError() =>
      _controller.addError(StateError('purchase stream failed'));

  /// Closes the stream. Every suite calls it in its tear-down.
  Future<void> dispose() => _controller.close();

  void _emit(
    CarinaPurchaseStatus status, {
    bool pendingComplete = false,
    String? productID,
  }) => _controller.add([
    CarinaPurchase(
      purchaseId: 'purchase-1',
      productId: productID ?? testProductId,
      status: status,
      pendingCompletePurchase: pendingComplete,
    ),
  ]);
}
