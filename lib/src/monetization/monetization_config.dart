import 'package:flutter/widgets.dart' show IconData, immutable;

import 'monetization_strategy.dart';

/// What a forced purchase does instead of reaching the store.
enum ForcedPurchaseOutcome {
  /// No forcing: the store runs.
  real,

  /// Grants, without a transaction.
  success,

  /// Fails, without a transaction.
  error,

  /// Returns to idle, as a user backing out does.
  canceled,

  /// Stops in `purchasing` and stays there.
  pending,
}

/// What a forced restore does instead of reaching the store.
enum ForcedRestoreOutcome {
  /// No forcing: the store runs.
  real,

  /// Grants, as an owned purchase does.
  restored,

  /// Finds nothing to restore.
  notFound,

  /// Fails.
  error,

  /// Stops in `restoring` and stays there.
  pending,
}

/// One line of the paywall's value proposition, supplied by the app.
///
/// Carina ships none: what the purchase buys is the app's claim to make, and
/// "unlimited books" is a sentence only a reading app can write.
@immutable
class PaywallFeature {
  /// Declares one line: a glyph and an already-localized [label].
  const PaywallFeature({required this.icon, required this.label});

  /// The line's glyph.
  final IconData icon;

  /// The line's text, already in the user's language.
  final String label;
}

/// The app's monetization settings.
///
/// Everything a framework cannot know: which strategy, which product ids, what
/// the purchase buys. The five override fields are configuration rather than
/// debug state, which is what lets the facet read them unconditionally and
/// keeps every debug-mode check out of it entirely — a release build simply
/// never sets them, while the debug overlay and the test suites set them the
/// same way.
@immutable
class MonetizationConfig {
  /// Declares an app's monetization. Every field has a default, and the
  /// defaults add up to "this app charges nothing".
  const MonetizationConfig({
    this.strategy = MonetizationStrategy.none,
    this.productIds = const <String>{},
    this.paywallFeatures = const <PaywallFeature>[],
    this.restoreTimeout = const Duration(seconds: 3),
    this.storeAvailableOverride,
    this.productIdOverride,
    this.productPriceOverride,
    this.productTitleOverride,
    this.productDescriptionOverride,
    this.productPriceFallback,
    this.productTitleFallback,
    this.productDescriptionFallback,
    this.entitlementOverride,
    this.purchaseOutcome = ForcedPurchaseOutcome.real,
    this.restoreOutcome = ForcedRestoreOutcome.real,
  });

  /// How this app charges.
  final MonetizationStrategy strategy;

  /// The app's store product ids. Carina ships none of its own: the donor's
  /// `fablum_lifetime_unlock_03052026` is a date-suffixed app value.
  final Set<String> productIds;

  /// The lines the paywall lists under its caption.
  final List<PaywallFeature> paywallFeatures;

  /// How long a restore waits for the store before calling it empty.
  final Duration restoreTimeout;

  /// Forces store availability. Null leaves it to the store.
  final bool? storeAvailableOverride;

  /// Replaces [productIds] — a sandbox id, or the one a tester is on.
  final String? productIdOverride;

  /// Replaces the loaded product's price string.
  final String? productPriceOverride;

  /// Replaces the loaded product's name.
  ///
  /// A forced store has no product behind it, so without this the paywall has
  /// no name to print. Apps that force a store for review builds or for a
  /// screenshot pass supply the three the store would have answered with.
  final String? productTitleOverride;

  /// Replaces the loaded product's description.
  final String? productDescriptionOverride;

  /// The price an app declares for a store that answered nothing. Resolved
  /// *after* a loaded product, never before it.
  final String? productPriceFallback;

  /// The name an app declares for a store that answered nothing. Resolved
  /// *after* a loaded product, never before it.
  final String? productTitleFallback;

  /// The description an app declares for a store that answered nothing.
  /// Resolved *after* a loaded product, never before it.
  final String? productDescriptionFallback;

  /// Forces the entitlement answer every surface reads. Null leaves it to the
  /// app's rule.
  final bool? entitlementOverride;

  /// What a purchase does instead of reaching the store.
  final ForcedPurchaseOutcome purchaseOutcome;

  /// What a restore does instead of reaching the store.
  final ForcedRestoreOutcome restoreOutcome;

  /// The ids to query and charge for, with [productIdOverride] applied.
  Set<String> get resolvedProductIds =>
      productIdOverride == null ? productIds : {productIdOverride!};

  /// This config with the named fields replaced. A null argument keeps what
  /// the config already had.
  MonetizationConfig copyWith({
    MonetizationStrategy? strategy,
    Set<String>? productIds,
    List<PaywallFeature>? paywallFeatures,
    Duration? restoreTimeout,
    bool? storeAvailableOverride,
    String? productIdOverride,
    String? productPriceOverride,
    String? productTitleOverride,
    String? productDescriptionOverride,
    String? productPriceFallback,
    String? productTitleFallback,
    String? productDescriptionFallback,
    bool? entitlementOverride,
    ForcedPurchaseOutcome? purchaseOutcome,
    ForcedRestoreOutcome? restoreOutcome,
  }) => MonetizationConfig(
    strategy: strategy ?? this.strategy,
    productIds: productIds ?? this.productIds,
    paywallFeatures: paywallFeatures ?? this.paywallFeatures,
    restoreTimeout: restoreTimeout ?? this.restoreTimeout,
    storeAvailableOverride:
        storeAvailableOverride ?? this.storeAvailableOverride,
    productIdOverride: productIdOverride ?? this.productIdOverride,
    productPriceOverride: productPriceOverride ?? this.productPriceOverride,
    productTitleOverride: productTitleOverride ?? this.productTitleOverride,
    productDescriptionOverride:
        productDescriptionOverride ?? this.productDescriptionOverride,
    productPriceFallback: productPriceFallback ?? this.productPriceFallback,
    productTitleFallback: productTitleFallback ?? this.productTitleFallback,
    productDescriptionFallback:
        productDescriptionFallback ?? this.productDescriptionFallback,
    entitlementOverride: entitlementOverride ?? this.entitlementOverride,
    purchaseOutcome: purchaseOutcome ?? this.purchaseOutcome,
    restoreOutcome: restoreOutcome ?? this.restoreOutcome,
  );
}
