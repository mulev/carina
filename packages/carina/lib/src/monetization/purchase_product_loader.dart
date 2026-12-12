import '../utils/carina_logger.dart';
import 'purchase_state.dart';
import 'purchase_store.dart';
import 'purchase_types.dart';

/// The log channel every line in this facet carries.
const monetizationLogChannel = 'Monetization';

/// Resolves [productIds] into the products [store] actually sells.
///
/// Reports [PurchaseState.idle] when the store is unreachable and
/// [PurchaseState.error] when it refuses the query; both return an empty list,
/// which is the "nothing to sell" case the caller already handles. Ids the
/// store does not know are logged by name and dropped — that is a
/// misconfigured product id, and naming it is the only way anyone finds out.
Future<List<CarinaProduct>> loadMonetizationProducts({
  required PurchaseStore store,
  required Set<String> productIds,
  required void Function(PurchaseState) onStateChange,
}) async {
  if (!await _isAvailable(store, onStateChange)) return const [];

  final query = await _query(store, productIds, onStateChange);
  if (query == null) return const [];

  final found = query.products
      .where((product) => productIds.contains(product.id))
      .toList();
  if (found.length < productIds.length) {
    CarinaLogger.info(
      'queryProducts — asked for $productIds, got '
      '${found.map((p) => p.id).toList()}, notFoundIds=${query.notFoundIds}',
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

Future<CarinaProductQuery?> _query(
  PurchaseStore store,
  Set<String> productIds,
  void Function(PurchaseState) onStateChange,
) async {
  try {
    final response = await store.queryProducts(productIds);
    final error = response.error;
    if (error != null) {
      CarinaLogger.error(
        'queryProducts refused: ${error.message}',
        channel: monetizationLogChannel,
        error: error,
      );
      onStateChange(PurchaseState.error);
      return null;
    }
    return response;
  } on Object catch (error, stack) {
    CarinaLogger.error(
      'queryProducts threw',
      channel: monetizationLogChannel,
      error: error,
      stackTrace: stack,
    );
    onStateChange(PurchaseState.error);
    return null;
  }
}
