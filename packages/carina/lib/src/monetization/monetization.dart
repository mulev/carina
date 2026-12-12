import 'entitlement.dart';
import 'monetization_config.dart';
import 'purchase_service.dart';
import 'purchase_store.dart';
import 'stored_entitlement.dart';

/// The facet assembled from one [MonetizationConfig].
///
/// The only place a strategy turns into objects: an app builds this in its
/// `CarinaConfig.onReady`, or registers it as a `CarinaRegistration`, and
/// hands [entitlement] to whatever gates. An app whose config carries no
/// monetization never builds it, and carina links no billing plugin either
/// way — the store arrives from `package:carina_iap/carina_iap.dart`, or
/// from an adapter the app wrote.
class Monetization {
  Monetization._(this.entitlement, this.purchases);

  /// Builds the facet for [config].
  ///
  /// [entitlement] replaces the default rule — fablum passes its count rule,
  /// komiro its format rule. [store] is what the two selling strategies buy
  /// through: `InAppPurchaseStore()` from `carina_iap` for the Apple and
  /// Google stores, a fake in a suite, an app's own adapter anywhere else.
  ///
  /// Throws an [ArgumentError] when [config] names a strategy that sells and
  /// no [store] was passed, because carina has no store of its own to fall
  /// back to.
  factory Monetization.fromConfig(
    MonetizationConfig config, {
    CarinaEntitlement? entitlement,
    PurchaseStore? store,
  }) {
    if (entitlement == null && config.strategy.entitledWithoutPurchase) {
      return Monetization._(const UnmeteredEntitlement(), null);
    }
    final resolved = entitlement ?? StoredEntitlement();
    if (!config.strategy.requiresStore) return Monetization._(resolved, null);
    if (store == null) {
      throw ArgumentError.value(
        null,
        'store',
        'MonetizationStrategy.${config.strategy.name} sells through a store '
            'and carina ships none. Pass InAppPurchaseStore() from '
            'package:carina_iap, or your own PurchaseStore',
      );
    }
    return Monetization._(
      resolved,
      CarinaPurchaseService(
        store: store,
        entitlement: resolved,
        config: config,
      ),
    );
  }

  /// What every gate in the app asks.
  final CarinaEntitlement entitlement;

  /// The store lifecycle, or null when this strategy sells nothing.
  final CarinaPurchaseService? purchases;

  /// Reads what a previous launch persisted, then loads the products.
  Future<void> initialize() async {
    final stored = entitlement;
    if (stored is StoredEntitlement) await stored.load();
    await purchases?.initialize();
  }

  /// Closes the store subscription.
  void dispose() => purchases?.dispose();
}
