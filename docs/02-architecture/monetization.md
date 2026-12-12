# Monetization

Purchase plumbing, an entitlement rule the app writes, and a paywall the app
can replace.

```dart
import 'package:carina/monetization.dart';
import 'package:carina_iap/carina_iap.dart';          // the store adapter

final monetization = Monetization.fromConfig(
  const MonetizationConfig(
    strategy: MonetizationStrategy.lifetimeUnlock,
    productIds: {'com.example.app.unlock'},   // yours
    paywallFeatures: [                        // your claims
      PaywallFeature(icon: Icons.all_inclusive, label: 'As many as you like'),
    ],
  ),
  entitlement: MyRule(),                      // yours
  store: InAppPurchaseStore(),                // or your own PurchaseStore
);
await monetization.initialize();
```

Carina ships no product id, no price, no limit and no tier. It cannot: a
framework that names a number has already decided what the app sells.

## The rule is the app's

The two donor apps gate on different things. fablum counts items — five free,
then pay, with the count coming from `SELECT COUNT(*) FROM books`. komiro looks
at the format — EPUB and PDF free, CBZ and Divina paid. Put either rule in a
framework and the other app cannot use it.

So carina ships the question, not the answer:

```dart
abstract interface class CarinaEntitlement implements Listenable {
  bool get isEntitled;
  bool allows({Object? subject, int quantity = 1});
  Future<void> grant();
}
```

`subject` is an app payload carried through untouched; `quantity` is how many
the caller is about to add. Those two parameters are exactly what the two donor
rules need, and nothing else is offered — a rule needing more state closes over
it.

**fablum's count rule, in fablum:**

```dart
class BookQuotaEntitlement extends ChangeNotifier implements CarinaEntitlement {
  static const freeBookLimit = 5;             // fablum's number, in fablum

  @override
  bool allows({Object? subject, int quantity = 1}) =>
      isEntitled || _lifetimeCount + quantity <= freeBookLimit;
}
```

**komiro's format rule, in komiro:**

```dart
class FreeKindEntitlement extends ChangeNotifier implements CarinaEntitlement {
  final Set<ItemKind> _freeKinds;             // komiro passes {epub, pdf}

  @override
  bool allows({Object? subject, int quantity = 1}) =>
      isEntitled || _freeKinds.contains(subject);
}
```

Both are in `test/monetization/entitlement_worked_examples_test.dart`, asserted
against the same contract and the same `StoredEntitlement` for persistence.
That suite is what keeps the seam honest: if a future change makes either rule
inexpressible, it fails.

The counter widget does not come across either. "3 of 5 books" renders a rule
carina does not own, so an app draws its own into the Phase 18 collection-chrome
slot, reading whatever its entitlement exposes.

## The four strategies

| Strategy | Entitlement | Purchase service | Store queried |
|---|---|---|---|
| `none` | `UnmeteredEntitlement` | — | no |
| `paidUpfront` | `UnmeteredEntitlement` | — | no |
| `lifetimeUnlock` | `StoredEntitlement` | yes | yes |
| `subscription` | `StoredEntitlement` | yes | yes |

An injected entitlement always wins over the default, including under a free
strategy. Both store strategies buy through `PurchaseStore.buy` — the stores
route auto-renewing subscriptions the same way.

## The store seam

Six methods, every one of them in a type carina owns:

```dart
abstract interface class PurchaseStore {
  Stream<List<CarinaPurchase>> get purchaseStream;
  Future<bool> isAvailable();
  Future<CarinaProductQuery> queryProducts(Set<String> identifiers);
  Future<bool> buy(CarinaProduct product);
  Future<void> restorePurchases();
  Future<void> completePurchase(CarinaPurchase purchase);
}
```

`CarinaProduct`, `CarinaPurchase`, `CarinaPurchaseStatus`, `CarinaStoreError`
and `CarinaProductQuery` live in `purchase_types.dart` and carry what a store
tells an app: a price both formatted and raw, where a purchase got to, and why
a call failed. An app implementing this seam names nothing from a billing
plugin, and neither does any signature `package:carina/monetization.dart`
publishes.

`InAppPurchaseStore` is the adapter over `in_app_purchase`, and it lives in
`packages/carina_iap/`, a package of its own. Carina names the plugin nowhere, so a
strategy that sells arrives with its store: `Monetization.fromConfig` throws
an `ArgumentError` naming `carina_iap` rather than falling back to an adapter
carina no longer has. Two store calls need the store's own objects —
`buyNonConsumable` takes a `ProductDetails` the plugin issued, `completePurchase`
takes the `PurchaseDetails` it delivered — so the adapter keeps both behind the
ids it published instead of letting either cross the seam. A product no query
returned cannot be bought, which is the store's rule, not carina's. A purchase
that arrives with no `purchaseID`, as some Android pending purchases do, is
keyed by its product id: one product has at most one live purchase.

## Purchase lifecycle

`CarinaPurchaseService` subscribes to the store's update stream once, and maps
each update onto one observable state:

| `CarinaPurchaseStatus` | `PurchaseState` | Effect |
|---|---|---|
| `pending` | `purchasing` | Keep the purchase UI in progress. |
| `purchased` | `purchased` | Grant, then acknowledge the transaction. |
| `restored` | `restored` | Grant, acknowledge, and resolve the pending restore. |
| `error` | `error` | Grant nothing. |
| `canceled` | `idle` | Grant nothing. |

An update naming another product is ignored, with one exception: Google Play
delivers canceled and failed updates with an empty `productId`, and those are
treated as ours so the state machine can leave `purchasing`.

A restore resolves through a single completer. A second tap waits on the first
call rather than starting a second store round, and `restoreTimeout` resolves
the completer itself, so a re-entrant caller cannot hang on a restore that only
ever timed out. The timeout is `MonetizationConfig.restoreTimeout` (3 seconds by
default); a caller that carries its own passes
`restorePurchases(restoreTimeout:)`, where `Duration.zero` — the default, and
what every surface carina draws passes — means "use the configured one".

## Stored state

| Key | Value | Purpose |
|---|---|---|
| `carina_entitled` | `bool` | Whether the entitlement has been granted. Rename it with `StoredEntitlement(key:)`. |

`StoredEntitlement.load()` reads it. On the launch that finds no key at all it
asks the injected `grantOnFirstRun` callback whether this install predates
monetization, and writes the answer either way — so an app that shipped free
before it charged can grandfather its existing users without carina knowing what
"existing" means:

```dart
StoredEntitlement(
  grantOnFirstRun: () async => await myDatabase.itemCount() > 0,
);
```

The probe runs once. A user who adds items after that first launch is not
grandfathered, which is the donor's behaviour and the one the ported suite pins.

### The key a paying user already has

An app adopting carina with customers already on it passes the key its
released versions wrote, and nothing else changes:

```dart
StoredEntitlement(key: 'premium_unlocked');
```

Without it the flag is read from `carina_entitled`, which no shipped release
ever wrote: every paying customer would read back as un-entitled on the first
launch after the upgrade and be asked to buy what they already own. The
parameter is optional and the default is the key above, so an app adopting
carina before it charges anyone needs nothing.

## Receipt verification ceiling

Carina trusts the store's `purchased` and `restored` callbacks. It runs no
server-side and no local cryptographic receipt verification, and it ships no
backend to run one against.

For `lifetimeUnlock` this is the policy fablum shipped: StoreKit and Play
Billing gate those callbacks behind their own transaction systems, and the
residual risk on one non-consumable is acceptable.

For `subscription` the ceiling is sharper and worth stating plainly: **a granted
entitlement stands until a later restore contradicts it.** Carina does not poll
for expiry and does not see a lapsed renewal. An app that needs expiry
enforcement implements `CarinaEntitlement` over its own receipt check — the same
seam the count rule and the format rule go through.

## The five override tiers

1. **Config** — `MonetizationConfig`: strategy, product ids, feature lines,
   restore timeout, and the five forced-outcome fields. `CarinaPaywall.show`
   takes it as a `MonetizationConfig Function(BuildContext)` and calls it from
   the sheet's own builder, so an app whose feature lines are localized reads
   them on the route that shows them.
2. **Theme tokens** — every surface is built from `CarinaButton`,
   `CarinaBottomSheet`, `CarinaDialog` and `CarinaToast`, so
   `CarinaThemeOverrides` restyles the paywall without touching it.
3. **Swap an implementation** — pass your own `CarinaEntitlement` to
   `Monetization.fromConfig`, or your own `PurchaseStore` for a store
   `carina_iap` does not cover. The seam is written in carina's own types, so
   implementing it adds no billing plugin to your app.
4. **Replace the surface** — register a builder in `CarinaSlots.paywall` and
   pass those slots to `CarinaPaywall.show` or `guard`. Your widget is shown
   instead of carina's sheet, and whatever it pops is the answer.
5. **Opt out** — build no `Monetization` at all. Nothing in `carina.dart`
   references this facet, so an app that never imports
   `package:carina/monetization.dart` links no paywall and calls no store.

## The forced outcomes are config, not debug

`kDebugMode` does not appear anywhere in `lib/src/monetization/`, and that is
deliberate: a debug-only entitlement bypass compiled into a published framework
is a security hole in every app that depends on it. The overrides —
`storeAvailableOverride`, `productIdOverride`, `productPriceOverride`,
`productTitleOverride`, `productDescriptionOverride`, `entitlementOverride`,
`purchaseOutcome`, `restoreOutcome` — and the three declared fallbacks —
`productPriceFallback`, `productTitleFallback`, `productDescriptionFallback`
— are plain configuration the service reads unconditionally. A release build
never sets them; the debug overlay and the test suites set them the same way.

`productDetails` resolves the price, the title and the description in one
order: the configured override wins, then what the store answered, then the
app's declared fallback. A fallback needs no override beside it: it is what an
app shows whenever the store answered nothing, forced or simply empty. It
resolves after a loaded product, so it can never price a button over the one
the store returned. The one thing that outranks it is
`storeAvailableOverride: false`, which sells nothing at all.

Resolving a product is not the same as being able to sell it.
`productDetails` answers *what to show*; `isAvailable`
(`storeAvailableOverride ?? products.isNotEmpty`) answers *whether it can be
sold*, and the sheet draws a buy button only where both agree. A build that
declares a fallback over a store that answered nothing therefore gets the
unavailable notice and the retry button, not a priced button whose every tap
would end in `PurchaseState.error`; a forced store, sellable by declaration,
still prices its button from the fallback.

One rule decides entitlement on every surface: `config.entitlementOverride ??
entitlement.isEntitled`. That is what the status row, the nudge and `guard` all
read, so a forced value cannot mean one thing in one place and another
elsewhere.

## The gate an app writes once

```dart
await CarinaPaywall.guard(
  context,
  entitlement: monetization.entitlement,
  purchases: monetization.purchases,   // null when nothing is for sale
  subject: kind,                       // whatever your rule reasons about
  quantity: files.length,
  action: () => importer.add(files),
);
```

Allowed → the action runs. Denied → the paywall opens, and the action runs only
if the rule allows it afterwards. With `purchases` null there is nothing to
open, so the rule's answer is final and one call site serves every strategy.

## When the nudge's future completes

`UnlockNudge.show` completes when the paywall its call to action opened has
closed — not when the dialog pops. The CTA pops the dialog first, so the sheet
is pushed while the dialog's own future is resolving; the nudge holds that
sheet's future and awaits it afterwards. A caller may therefore pop its own
route the moment `show` returns, which is what the donor apps' readers do.

## Remote configuration

Not here. fablum's CHANGELOG 3.0.1 records the free limit moving off a server
into a local constant, and carina keeps the simpler end: an app that wants a
remote number reads it through the Phase 6 observability slot and builds its own
`MonetizationConfig` from it before boot. This facet depends on no network
beyond the store.

## Dependency

None. The billing SDK lives in `packages/carina_iap/`, a sibling package an app adds by
name, and `in_app_purchase: ^3.3.0` (resolved 3.3.1), BSD-3-Clause, The Flutter
Authors, is recorded with its licence there and in
[dependencies.md](../04-development/dependencies.md).

It had to leave carina because it is a *plugin*, and a plugin registers
natively in every app that depends on the package declaring it, imported or
not — see
[overview.md § The plugin problem](overview.md#the-plugin-problem). So the
Play Billing and StoreKit implementations used to ship inside every carina
app's binary, including the ones that sell nothing. An app that sells
something adds `carina_iap`; an app that does not links neither.
