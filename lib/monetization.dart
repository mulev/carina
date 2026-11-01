/// Carina's monetization: the injected entitlement predicate and the paywall
/// surfaces that consult it.
///
/// Carina ships no product id, no price, no limit and no tier. What it ships
/// is the shape of a rule — one `CarinaEntitlement` the app implements — plus
/// the purchase plumbing every app writes the same way: the store seam, the
/// state machine, the paywall, the settings section and the nudge.
///
/// Receipts are not verified; see `docs/02-architecture/monetization.md` for
/// that ceiling and for the five override tiers.
library;

export 'src/monetization/entitlement.dart';
export 'src/monetization/in_app_purchase_store.dart';
export 'src/monetization/monetization.dart';
export 'src/monetization/monetization_config.dart';
export 'src/monetization/monetization_settings_sheet.dart';
export 'src/monetization/monetization_strategy.dart';
export 'src/monetization/paywall_sheet.dart';
export 'src/monetization/purchase_product_loader.dart';
export 'src/monetization/purchase_service.dart';
export 'src/monetization/purchase_state.dart';
export 'src/monetization/purchase_store.dart';
export 'src/monetization/purchase_types.dart';
export 'src/monetization/stored_entitlement.dart';
export 'src/monetization/unlock_nudge.dart';
