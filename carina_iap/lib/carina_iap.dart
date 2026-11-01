/// Carina's `in_app_purchase`-backed `PurchaseStore`.
///
/// A separate package rather than part of carina, which is what makes the
/// billing SDK opt-in: a plugin in a package's pubspec is registered in every
/// app that depends on it, whatever that app imports, so an app that sells
/// nothing adds no `carina_iap` and links neither Play Billing nor StoreKit.
///
/// ```dart
/// final monetization = Monetization.fromConfig(
///   const MonetizationConfig(
///     strategy: MonetizationStrategy.lifetimeUnlock,
///     productIds: {'com.example.app.unlock'},
///   ),
///   store: InAppPurchaseStore(),
/// );
/// ```
library;

export 'src/in_app_purchase_store.dart';
