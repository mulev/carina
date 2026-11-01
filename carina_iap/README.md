# carina_iap

The store half of [carina](https://pub.dev/packages/carina)'s monetization:
`in_app_purchase` behind the `PurchaseStore` interface carina publishes.

```yaml
dependencies:
  carina_iap: ^0.1.0
```

Not on pub.dev yet: it resolves `carina: ^0.1.0`, so `carina 0.1.0` publishes
first. Until then an app takes both from a checkout by path and overrides
`carina` to the same one.

**A separate package on purpose.** A plugin in a package's pubspec is
registered through `GeneratedPluginRegistrant` in every app that depends on
it, whatever that app imports. Holding `in_app_purchase` here means an app
that sells nothing links neither Play Billing nor StoreKit — it just never
adds this package.

## What it ships

One class. `InAppPurchaseStore` implements carina's six-method `PurchaseStore`
and maps the plugin's value objects onto carina's own: `ProductDetails` to
`CarinaProduct`, `PurchaseDetails` to `CarinaPurchase`, `IAPError` to
`CarinaStoreError`.

## Using it

```dart
import 'package:carina/monetization.dart';
import 'package:carina_iap/carina_iap.dart';

final monetization = Monetization.fromConfig(
  const MonetizationConfig(
    strategy: MonetizationStrategy.lifetimeUnlock,
    productIds: {'com.example.app.unlock'},
  ),
  store: InAppPurchaseStore(),
);
await monetization.initialize();
```

`store` is the only thing this package contributes. Everything else — the
entitlement rule, the purchase state machine, the paywall, the settings
section and the nudge — comes from `package:carina/monetization.dart` and
works the same against any `PurchaseStore`.

## Two plugin objects stay here

`buyNonConsumable` takes a `ProductDetails` the plugin issued itself, and
`completePurchase` takes the `PurchaseDetails` it delivered. Neither crosses
the seam: the adapter keeps both behind the ids it published, so a product no
query returned cannot be bought — the store's rule, not carina's — and a
purchase that arrives with no `purchaseID`, as some Android pending purchases
do, is keyed by its product id.

An app on a store this package does not cover implements `PurchaseStore`
itself and does not add this package. The seam is written in carina's own
types, so doing that adds no billing plugin either.
