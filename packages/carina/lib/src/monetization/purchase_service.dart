import 'dart:async';

import '../utils/carina_logger.dart';
import 'entitlement.dart';
import 'monetization_config.dart';
import 'purchase_product_loader.dart';
import 'purchase_state.dart';
import 'purchase_store.dart';
import 'purchase_types.dart';

/// Runs the store lifecycle for the products an app configured.
///
/// The donor's state machine, with the singleton taken out: the store, the
/// entitlement and the config all arrive through the constructor, which is
/// what makes it testable and what removes every debug-gated branch — the
/// forced outcomes are config a release build never sets, not a debug mode the
/// framework checks for.
///
/// Receipts are not verified. The store's `purchased` and `restored` callbacks
/// are trusted, which for a subscription means the entitlement stands until a
/// later restore contradicts it. See `docs/02-architecture/monetization.md`.
class CarinaPurchaseService {
  /// Charges for [config]'s products through [store], granting [entitlement].
  CarinaPurchaseService({
    required this._store,
    required this._entitlement,
    required this._config,
  });

  final PurchaseStore _store;
  final CarinaEntitlement _entitlement;
  final MonetizationConfig _config;
  final _stateController = StreamController<PurchaseState>.broadcast();

  StreamSubscription<List<CarinaPurchase>>? _subscription;
  List<CarinaProduct> _products = const [];
  PurchaseState _state = PurchaseState.idle;
  Completer<RestoreOutcome>? _restoreCompleter;

  /// Every state the lifecycle passes through, for a surface to follow.
  Stream<PurchaseState> get stateStream => _stateController.stream;

  /// Where the lifecycle is now.
  PurchaseState get state => _state;

  /// Whether there is anything to sell, with the configured override applied.
  bool get isAvailable =>
      _config.storeAvailableOverride ?? _products.isNotEmpty;

  /// The product to charge for, resolved in three tiers: the configured
  /// override, then what the store answered, then what the app declared as a
  /// fallback.
  ///
  /// Carina invents no title, description or price of its own. A forced store
  /// over a store that answered shows that product; over a store that
  /// answered nothing it shows what the app declared through
  /// [MonetizationConfig], and empty strings where it declared nothing.
  CarinaProduct? get productDetails {
    if (_config.storeAvailableOverride == false) return null;
    final base = _products.isEmpty ? null : _products.first;
    final declared =
        _config.storeAvailableOverride == true ||
        _config.productIdOverride != null ||
        _config.productPriceOverride != null ||
        _config.productTitleOverride != null ||
        _config.productDescriptionOverride != null ||
        _config.productPriceFallback != null ||
        _config.productTitleFallback != null ||
        _config.productDescriptionFallback != null;
    if (!declared) return base;
    return CarinaProduct(
      id: _config.productIdOverride ?? base?.id ?? '',
      title:
          _config.productTitleOverride ??
          base?.title ??
          _config.productTitleFallback ??
          '',
      description:
          _config.productDescriptionOverride ??
          base?.description ??
          _config.productDescriptionFallback ??
          '',
      price:
          _config.productPriceOverride ??
          base?.price ??
          _config.productPriceFallback ??
          '',
      rawPrice: base?.rawPrice ?? 0,
      currencyCode: base?.currencyCode ?? '',
      currencySymbol: base?.currencySymbol ?? '',
    );
  }

  /// Subscribes to the store's updates and loads the configured products.
  Future<void> initialize() async {
    _subscription ??= _store.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (Object error) {
        CarinaLogger.error(
          'purchase stream failed',
          channel: monetizationLogChannel,
          error: error,
        );
        // The subscription lives as long as the app, so this can land
        // mid-restore. Releasing the restore here is what keeps one in flight
        // from waiting out its timeout instead.
        _completeRestore(RestoreOutcome.failed);
        _setState(PurchaseState.error);
      },
    );
    _products = await loadMonetizationProducts(
      store: _store,
      productIds: _config.resolvedProductIds,
      onStateChange: _setState,
    );
  }

  /// Starts a purchase. The answer is whether the store accepted the request,
  /// not whether the purchase completed — that arrives on [stateStream].
  Future<bool> purchase() async {
    switch (_config.purchaseOutcome) {
      case ForcedPurchaseOutcome.success:
        _setState(PurchaseState.purchasing);
        await _entitlement.grant();
        _setState(PurchaseState.purchased);
        return true;
      case ForcedPurchaseOutcome.error:
        _setState(PurchaseState.purchasing);
        _setState(PurchaseState.error);
        return false;
      case ForcedPurchaseOutcome.canceled:
        _setState(PurchaseState.purchasing);
        _setState(PurchaseState.idle);
        return false;
      case ForcedPurchaseOutcome.pending:
        _setState(PurchaseState.purchasing);
        return true;
      case ForcedPurchaseOutcome.real:
        break;
    }

    final product = productDetails;
    if (product == null) return false;
    _setState(PurchaseState.purchasing);
    try {
      final launched = await _store.buy(product);
      if (!launched) {
        // The platform never opened the billing sheet, so no purchase update
        // is coming. Staying in `purchasing` spins the paywall's buy button
        // for the life of the service.
        CarinaLogger.warning(
          'the store declined to start the purchase',
          channel: monetizationLogChannel,
        );
        _setState(PurchaseState.error);
      }
      return launched;
    } on Object catch (error, stack) {
      CarinaLogger.error(
        'buy threw',
        channel: monetizationLogChannel,
        error: error,
        stackTrace: stack,
      );
      _setState(PurchaseState.error);
      return false;
    }
  }

  /// Asks the store for an owned purchase, and grants when it finds one.
  ///
  /// [restoreTimeout] is how long this one call waits before calling the
  /// restore empty. [Duration.zero] — the default, and what every surface
  /// carina draws passes — means [MonetizationConfig.restoreTimeout]: a
  /// restore given no time at all is not a restore.
  Future<bool> restorePurchases({
    Duration restoreTimeout = Duration.zero,
  }) async {
    switch (_config.restoreOutcome) {
      case ForcedRestoreOutcome.restored:
        _setState(PurchaseState.restoring);
        await _entitlement.grant();
        _setState(PurchaseState.restored);
        return true;
      case ForcedRestoreOutcome.notFound:
        _setState(PurchaseState.restoring);
        _setState(PurchaseState.idle);
        return false;
      case ForcedRestoreOutcome.error:
        _setState(PurchaseState.restoring);
        _setState(PurchaseState.error);
        return false;
      case ForcedRestoreOutcome.pending:
        _setState(PurchaseState.restoring);
        return false;
      case ForcedRestoreOutcome.real:
        break;
    }

    final active = _restoreCompleter;
    if (active != null && !active.isCompleted) {
      // A double tap on "Restore" is one restore: the second caller waits on
      // the first call's completer instead of starting a second store round.
      return active.future.then(_wasRestored);
    }

    final completer = Completer<RestoreOutcome>();
    _restoreCompleter = completer;
    _setState(PurchaseState.restoring);
    try {
      await _store.restorePurchases();
    } on Object catch (error, stack) {
      CarinaLogger.error(
        'restorePurchases threw',
        channel: monetizationLogChannel,
        error: error,
        stackTrace: stack,
      );
      _completeRestore(RestoreOutcome.failed);
      if (identical(_restoreCompleter, completer)) _restoreCompleter = null;
      _setState(PurchaseState.error);
      return false;
    }

    final outcome = await completer.future.timeout(
      restoreTimeout == Duration.zero ? _config.restoreTimeout : restoreTimeout,
      onTimeout: () {
        // Resolve the completer itself, not just the future awaited here: a
        // re-entrant caller is waiting on the completer and would otherwise
        // hang on a restore that only ever timed out.
        _completeRestore(RestoreOutcome.empty);
        return RestoreOutcome.empty;
      },
    );
    final restored = _wasRestored(outcome);
    if (!restored && _state == PurchaseState.restoring) {
      _setState(PurchaseState.idle);
    }
    if (identical(_restoreCompleter, completer)) _restoreCompleter = null;
    CarinaLogger.debug(
      'restore completed outcome=${outcome.value}',
      channel: monetizationLogChannel,
    );
    return restored;
  }

  /// Closes the store subscription and the state stream.
  void dispose() {
    _subscription?.cancel();
    _subscription = null;
    if (!_stateController.isClosed) _stateController.close();
  }

  Future<void> _handlePurchaseUpdates(List<CarinaPurchase> purchases) async {
    for (final purchase in purchases) {
      if (!_isOurs(purchase)) continue;
      switch (purchase.status) {
        case CarinaPurchaseStatus.pending:
          _setState(PurchaseState.purchasing);
        case CarinaPurchaseStatus.purchased:
          await _grantAndComplete(purchase, PurchaseState.purchased);
        case CarinaPurchaseStatus.restored:
          await _grantAndComplete(purchase, PurchaseState.restored);
        case CarinaPurchaseStatus.error:
          CarinaLogger.error(
            'purchase failed: ${purchase.error?.message}',
            channel: monetizationLogChannel,
            error: purchase.error,
          );
          _completeRestore(RestoreOutcome.failed);
          _setState(PurchaseState.error);
        case CarinaPurchaseStatus.canceled:
          _completeRestore(RestoreOutcome.canceled);
          _setState(PurchaseState.idle);
      }
    }
  }

  /// Whether [purchase] is one of ours.
  ///
  /// Google Play delivers canceled and failed updates with an empty
  /// `productId`. Those are treated as ours so the state machine can recover;
  /// an update naming somebody else's product is not.
  bool _isOurs(CarinaPurchase purchase) {
    if (_config.resolvedProductIds.contains(purchase.productId)) return true;
    return purchase.productId.isEmpty &&
        (purchase.status == CarinaPurchaseStatus.canceled ||
            purchase.status == CarinaPurchaseStatus.error);
  }

  Future<void> _grantAndComplete(
    CarinaPurchase purchase,
    PurchaseState successState,
  ) async {
    await _entitlement.grant();
    if (purchase.pendingCompletePurchase) {
      await _store.completePurchase(purchase);
    }
    _setState(successState);
    if (successState == PurchaseState.restored) {
      _completeRestore(RestoreOutcome.restored);
    }
  }

  void _completeRestore(RestoreOutcome outcome) {
    final completer = _restoreCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete(outcome);
    }
  }

  static bool _wasRestored(RestoreOutcome outcome) =>
      outcome == RestoreOutcome.restored;

  void _setState(PurchaseState state) {
    _state = state;
    CarinaLogger.debug(
      'state → ${state.name}',
      channel: monetizationLogChannel,
    );
    if (!_stateController.isClosed) _stateController.add(state);
  }
}
