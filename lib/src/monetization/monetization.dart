import 'entitlement.dart';
import 'in_app_purchase_store.dart';
import 'monetization_config.dart';
import 'purchase_service.dart';
import 'purchase_store.dart';
import 'stored_entitlement.dart';

/// The facet assembled from one [MonetizationConfig].
///
/// The only place a strategy turns into objects: an app builds this in its
/// `CarinaConfig.onReady`, or registers it as a `CarinaRegistration`, and
/// hands [entitlement] to whatever gates. An app whose config carries no
/// monetization never builds it, so no billing plugin is ever referenced from
/// its tree.
class Monetization {
  Monetization._(this.entitlement, this.purchases);

  /// Builds the facet for [config].
  ///
  /// [entitlement] replaces the default rule — fablum passes its count rule,
  /// komiro its format rule. [store] replaces the real plugin, which is what a
  /// suite and an app on an unsupported store both need.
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
    return Monetization._(
      resolved,
      CarinaPurchaseService(
        store: store ?? InAppPurchaseStore(),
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
