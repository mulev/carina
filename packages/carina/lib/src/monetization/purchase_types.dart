/// What the store knows about one product.
final class CarinaProduct {
  /// Describes the product the store sells under [id].
  const CarinaProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.rawPrice,
    required this.currencyCode,
    this.currencySymbol = '',
  });

  /// The identifier the app configured and the store knows the product by.
  final String id;

  /// The product's name, as the store has it.
  final String title;

  /// The product's description, as the store has it.
  final String description;

  /// Already formatted by the store in the device's locale, e.g. `£2.99`.
  final String price;

  /// The same amount as a number, for an app that formats its own.
  final double rawPrice;

  /// The ISO 4217 code of the currency [price] is in, e.g. `GBP`.
  final String currencyCode;

  /// The glyph that currency is written with, e.g. `£`.
  ///
  /// Empty where the store did not say. An app formatting its own price from
  /// [rawPrice] needs it; [price] already carries it.
  final String currencySymbol;
}

/// Where one purchase got to.
enum CarinaPurchaseStatus {
  /// The store is waiting on something — a parent's approval, a slow payment.
  pending,

  /// Paid for, and the content is owed.
  purchased,

  /// Already owned, handed back by a restore.
  restored,

  /// The store refused it.
  error,

  /// The user backed out.
  canceled,
}

/// One update the store pushed.
final class CarinaPurchase {
  /// Describes the update the store pushed for [productId].
  const CarinaPurchase({
    required this.purchaseId,
    required this.productId,
    required this.status,
    this.error,
    this.pendingCompletePurchase = false,
  });

  /// Stable per purchase, and what `PurchaseStore.completePurchase` takes: an
  /// adapter keeps the store's own object behind this id so no store type
  /// crosses the seam.
  final String purchaseId;

  /// The product this update is about.
  final String productId;

  /// Where the purchase got to.
  final CarinaPurchaseStatus status;

  /// Why the store refused, when [status] is [CarinaPurchaseStatus.error].
  final CarinaStoreError? error;

  /// The store requires an acknowledgement before it will consider this
  /// purchase delivered.
  final bool pendingCompletePurchase;
}

/// Why a store call failed, in the store's own words.
final class CarinaStoreError {
  /// Carries the store's [code] and [message] through unchanged.
  const CarinaStoreError({required this.code, required this.message});

  /// The store's own error code, e.g. `storekit_failed`.
  final String code;

  /// The store's own message, which is not written for a user to read.
  final String message;
}

/// What a product query came back with.
final class CarinaProductQuery {
  /// Describes a query that found [products] and missed [notFoundIds].
  const CarinaProductQuery({
    this.products = const [],
    this.notFoundIds = const [],
    this.error,
  });

  /// The products the store returned.
  final List<CarinaProduct> products;

  /// The ids the query asked for and the store does not sell.
  final List<String> notFoundIds;

  /// Why the store refused the query, when it refused it.
  final CarinaStoreError? error;
}
