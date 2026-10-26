import 'package:in_app_purchase/in_app_purchase.dart';

import '../utils/carina_logger.dart';
import 'purchase_state.dart';
import 'purchase_store.dart';

/// The log channel every line in this facet carries.
const monetizationLogChannel = 'Monetization';

/// Resolves [productIds] into the products [store] actually sells.
///
/// Reports [PurchaseState.idle] when the store is unreachable and
/// [PurchaseState.error] when it refuses the query; both return an empty list,
/// which is the "nothing to sell" case the caller already handles. Ids the
/// store does not know are logged by name and dropped — that is a
/// misconfigured product id, and naming it is the only way anyone finds out.
Future<List<ProductDetails>> loadMonetizationProducts({
  required PurchaseStore store,
  required Set<String> productIds,
  required void Function(PurchaseState) onStateChange,
}) async {
  if (!await _isAvailable(store, onStateChange)) return const [];

  final response = await _query(store, productIds, onStateChange);
  if (response == null) return const [];

  final found = response.productDetails
      .where((product) => productIds.contains(product.id))
      .toList();
  if (found.length < productIds.length) {
    CarinaLogger.info(
      'queryProductDetails — asked for $productIds, got '
      '${found.map((p) => p.id).toList()}, notFoundIDs=${response.notFoundIDs}',
      channel: monetizationLogChannel,
    );
  }
  return found;
}

Future<bool> _isAvailable(
  PurchaseStore store,
  void Function(PurchaseState) onStateChange,
) async {
  try {
    final available = await store.isAvailable();
    CarinaLogger.debug(
      'store.isAvailable → $available',
      channel: monetizationLogChannel,
    );
    if (available) return true;
    onStateChange(PurchaseState.idle);
  } on Object catch (error, stack) {
    CarinaLogger.error(
      'store.isAvailable threw',
      channel: monetizationLogChannel,
      error: error,
      stackTrace: stack,
    );
    onStateChange(PurchaseState.error);
  }
  return false;
}

Future<ProductDetailsResponse?> _query(
  PurchaseStore store,
  Set<String> productIds,
  void Function(PurchaseState) onStateChange,
) async {
  try {
    final response = await store.queryProductDetails(productIds);
    final error = response.error;
    if (error != null) {
      CarinaLogger.error(
        'queryProductDetails refused: ${error.message}',
        channel: monetizationLogChannel,
        error: error,
      );
      onStateChange(PurchaseState.error);
      return null;
    }
    return response;
  } on Object catch (error, stack) {
    CarinaLogger.error(
      'queryProductDetails threw',
      channel: monetizationLogChannel,
      error: error,
      stackTrace: stack,
    );
    onStateChange(PurchaseState.error);
    return null;
  }
}
