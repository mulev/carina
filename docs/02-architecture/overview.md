# Carina architecture

This page describes the whole of carina: what it contains, how an app plugs
into it, what runs at startup, and which rules the package holds itself to.
Read it before changing carina, and before building an app on it.

- [What carina is](#what-carina-is)
- [The whole system in one diagram](#the-whole-system-in-one-diagram)
- [What you write, and what you get](#what-you-write-and-what-you-get)
- [Facet reference](#facet-reference)
- [Extension points](#extension-points)
- [Startup](#startup)
- [Two runtime flows](#two-runtime-flows)
- [Three apps on the same framework](#three-apps-on-the-same-framework)
- [The plugin problem](#the-plugin-problem)
- [The package layout that shipped](#the-package-layout-that-shipped)
- [Rules for changing carina](#rules-for-changing-carina)

## What carina is

Carina is a Flutter package that supplies the parts of an app that are the
same in every app:

- an application shell: `runCarina()`, a splash gate, error handling,
  service registration, startup migrations
- a design system: 19 widgets and 6 token tables, in light and dark
- adaptive layout and 51 locales
- a generic domain layer: items, a collection of items, storage, progress
- surfaces over that domain: a collection grid, a remote catalog browser, an
  acquisition pipeline, a viewer shell, a paywall, in-app guidance, a help
  centre, a debug overlay

Carina does not know what your items are. It has no `Book`, no `Page`, no
`Recipe`. It stores a file without knowing its format, draws a card without
knowing what is on it, and sorts a collection without knowing what the sort
field means. Everything domain-specific is supplied by the app through the
extension points listed [below](#extension-points).

The package is split into 17 **facets**. Each facet is one `import`, and a
facet you do not import contributes no code to your binary. A build of the
reference app with every facet produces a 7,209,904-byte `libapp.so`; the same
app with the minimum produces 3,998,640 bytes.

## The whole system in one diagram

Every box is real: a barrel file, a class, or a package. Arrows point from the
thing that depends on the thing it depends upon. The diagram is an SVG — open
it on its own at [carina-architecture.svg](carina-architecture.svg) to zoom.

![The complete carina architecture: your app on top, then carina's surfaces, domain, chassis and foundation, with the adapter and tool packages at the bottom](carina-architecture.svg)


Three things the diagram is saying:

1. **Arrows never point up.** A surface may use the domain and the chassis; the
   chassis never reaches back into a surface. `lib/carina.dart` exports the
   chassis only — eight files, all under `lib/src/bootstrap/`.
2. **The app is above everything.** No file in `lib/src/` imports an app, and
   no file in `lib/src/` names an app's vocabulary. A test fails if one does.
3. **Dashed arrows are adapters.** `carina_firebase` and `carina_iap`
   implement interfaces the core declares, from their own packages. They are
   the model for every backend: if you want Sentry instead of Crashlytics,
   you write the four methods and the core never notices.

## What you write, and what you get

This is the reference app's entire `main.dart` — the real file, at
`example/lib/main.dart`:

```dart
final CarinaConfig appConfig = CarinaConfig(
  appId: carinaAppId,
  appName: carinaAppName,
  shakeChannelName: carinaShakeChannel,
  slots: CarinaSlots(
    home: (context) => PlantCollectionScreen(garden: appGarden),
    guidanceOverlay: appGuidanceOverlay,
  ),
  localizationsDelegates: [
    const FallbackMaterialLocalizationsDelegate(),
    const FallbackCupertinoLocalizationsDelegate(),
    ...CarinaLocalizations.localizationsDelegates,
    ...AppLocalizations.localizationsDelegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  services: [
    CarinaRegistration(
      id: 'monetization',
      apply: appMonetization.initialize,
      rollback: appMonetization.dispose,
    ),
    CarinaRegistration(
      id: 'plant_store',
      apply: openPlantStore,
      rollback: closePlantStore,
    ),
  ],
  onReady: appGarden.load,
  debugActions: (context) => CarinaDebugActions.builtIn,
);

void main() {
  HttpService.configure(userAgent: carinaUserAgent);
  runCarina(appConfig);
}
```

`carinaAppId`, `carinaAppName`, `carinaShakeChannel` and `carinaUserAgent` are
what `carina generate` writes into the app's own `lib/carina.g.dart` from
`carina.yaml` — see
[The generated config](../04-development/cli.md#the-generated-config).

Everything else the app writes falls into four groups.

**A model that satisfies `CarinaItem`.** Seven getters, implemented over
whatever fields the app already has. No base class, no adapter, no code
generation:

```dart
class Plant implements CarinaItem {
  @override String get id => ...;
  @override String get title => nickname;        // app's own field
  @override String? get subtitle => species.commonName;
  @override CoverSource? get cover => ...;
  @override ItemKind get kind => ...;
  @override DateTime get addedAt => ...;
  @override DateTime? get openedAt => lastWatered;  // "last opened" means
                                                    // "last watered" here
}
```

Carina sorts a garden by thirst without knowing the word "watered".

**A store, if the items are persisted.** `SqfliteItemStore` takes the app's
database factory, a schema with the app's extra columns, and a codec:

```dart
SqfliteItemStore<Plant>(
  factory: databaseFactory,
  path: p.join(await getDatabasesPath(), 'plants.db'),
  schema: ItemSchema(appColumns: [
    ItemColumn('latin_name', ItemColumnType.text),
    ItemColumn('repotted_at', ItemColumnType.integer),
  ]),
  codec: const PlantCodec(),
)
```

`repotted_at` is a column carina has no slot for. It is stored, returned, and
never read by the framework.

**Screens built from carina widgets.** The collection screen is a `Scaffold`
with one carina widget in its body:

```dart
CollectionGrid<Plant>(
  items: widget.garden.plants,
  onOpen: _open,
  actions: widget.garden.actionsFor,
  emptyState: Text(l10n.emptyCollection),
)
```

The grid, the cards, the long-press menu, the selection mode, the sort menu
and the empty state are carina's. What a plant is, where the list comes from,
what opening one does and what the menu offers are the app's.

**Its own strings.** Carina ships 51 locales for its own words — "Cancel",
"Retry", "Search". The app ships its own ARB files for its own words, and both
delegate lists are handed to `CarinaConfig` together.

## Facet reference

One row per facet. "Must supply" is what the app has to provide for that facet
to work at all.

| Facet | Import | What it gives you | Must supply |
|---|---|---|---|
| bootstrap | `package:carina/carina.dart` | `runCarina`, splash gate, error surface, service registration with rollback, startup migrations | `appId`, `appName`, a `home` slot |
| design_system | `design_system.dart` | `CarinaTheme`, colours, typography, spacing, radii, shadows; app bar, buttons, chips, dialogs, sheets, fields, toasts, FAB, skeletons, empty states | nothing |
| layout | `layout.dart` | `AdaptiveLayout` (phone/rail/wide from window width), orientation lock | nothing |
| l10n | `l10n.dart` | `CarinaLocalizations` in 51 locales, `LocaleNotifier` for in-app language choice | its own delegates alongside |
| utils | `utils.dart` | `CarinaLogger` with a pluggable `LogSink`, `StringSimilarity`, locale resolution, fallback localizations | nothing |
| services | `services.dart` | `HttpService` (timeouts, retries, connection cap), `ConnectivityService`, theme preference storage, external link launching | nothing |
| observability | `observability.dart` | Four ports and a registry; everything else in carina reports through them | an implementation, or nothing (no-ops) |
| items | `items.dart` | `CarinaItem`, `ItemKind`, `ItemKindRegistry`, `ItemStore`, `SqfliteItemStore`, progress storage with write coalescing, migrations | a model, kinds, a codec |
| images | `images.dart` | Disk-backed `RemoteImageCache`, decode ceiling, JPEG re-encode, generated cover art | nothing |
| collection | `collection.dart` | `CollectionGrid`, `CollectionList`, tiles and rows, sort, filter, search, selection, context menu | the item list and its actions |
| catalog | `catalog.dart` | A full remote-browse surface: breadcrumb trail, filter pills, search, paging, grouping, acquisition rows, capability records | a `CatalogSource` |
| acquisition | `acquisition.dart` | Download manager with retry and cancel, import pipeline, duplicate scan, fingerprinting, isolate worker pool | an `ItemProcessorRegistry` |
| viewer | `viewer.dart` | Viewer shell: chrome controller, top and bottom bars, page dock with fisheye lens, progress tracking | a `ViewerNavigator` and the rendering widget |
| monetization | `monetization.dart` | `Monetization`, paywall sheet, purchase service and state machine, stored entitlement, settings sheet, unlock nudge | product ids, an entitlement rule |
| guidance | `guidance.dart` | Lesson engine with budgets and caps, ledger, progress tracking, inline notes and spotlights | a lesson catalogue, surfaces |
| help | `help.dart` | Help sheet, hub, FAQ view with search | `HelpContent` — every word |
| debug | `debug.dart` | Debug overlay, built-in actions, shake trigger | nothing |

## Extension points

Each row is an interface in the core. The app, or an adapter package, supplies
the implementation.

| Interface | Declared in | Supplies | Shipped implementations |
|---|---|---|---|
| `CarinaItem` | `items` | what an item is | none — always the app's |
| `ItemKind` / `ItemKindRegistry` | `items` | the kinds an app holds, with extensions, MIME types and magic bytes | none |
| `ItemRowCodec` | `items` | model ↔ database row | none |
| `ItemStore` | `items` | storage | `SqfliteItemStore` |
| `ItemProcessorRegistry` | `acquisition` | one parser per kind, with an optional root-isolate continuation for plugin-bound work | none |
| `CatalogSource` | `catalog` | `fetch`, `probe`, `search` against a remote catalogue | `OpdsCatalogSource` |
| `OpdsEntryDialect` | `opds` | how one catalogue's quirks are read | standard |
| `ViewerNavigator` | `viewer` | where "page 4 of 9" comes from | none |
| `CarinaEntitlement` | `monetization` | what "unlocked" means | `StoredEntitlement` |
| `PurchaseStore` | `monetization` | the store transaction | `CarinaPurchaseService`'s default |
| `CrashReporter` | `observability` | crash reporting | `FirebaseCrashReporter` |
| `PerformanceMonitor` | `observability` | traces | `FirebasePerformanceMonitor` |
| `AnalyticsService` | `observability` | events | `FirebaseAnalyticsService` |
| `RemoteConfigService` | `observability` | remote flags | `FirebaseRemoteConfigService` |
| `LogSink` | `utils` | where warnings and errors go beyond the console | `CrashReporterLogSink` |
| `GuidancePresenter` | `guidance` | how a lesson is drawn | inline note, spotlight |

No type crossing a row of this table is a record. An app writes these
implementations, and a record is its field list, so a record on one of these
seams could never gain a field without breaking every app that implements it.
Rule 6 below names the suite that fails on one.

## Startup

`runCarina(config)` does six things, in this order.

```mermaid
sequenceDiagram
  participant main as main.dart
  participant run as runCarina
  participant reg as CarinaRegistry
  participant app as CarinaApp
  participant slots as your slots

  main->>run: runCarina(config)
  run->>run: 1. ensure the Flutter binding
  run->>run: 2. install error handlers
  run->>reg: 3. register services, in order
  Note over reg: every registration carries a rollback<br/>a failure rolls the earlier ones back<br/>and is reported rather than thrown
  run->>app: 4. runApp(CarinaApp)
  app->>slots: splash
  par minimum duration
    app->>app: splashMinimumDuration elapses
  and readiness
    app->>slots: 5. config.onReady()
    Note over app: a throw here is logged and reported<br/>and the splash still clears
  end
  app->>slots: home
  app->>app: 6. after first frame: startup migrations
```

Why it is arranged this way:

- **Error handlers before anything else**, so a failure during registration is
  reported rather than printed to a console nobody is reading.
- **A registration failure takes down only itself.** What came up stays up and
  the ones behind it are still applied; `rollback` undoes the failing
  registration's own partial state. A registration marked
  `isRequired: true` — the crash reporter, usually — stops the launch instead,
  because an app that cannot report what went wrong should not run.
- **The splash waits for both a floor and readiness.** The floor stops a fast
  device flashing the brand for 80ms; readiness stops a slow device showing an
  empty shelf. Whichever is longer wins.
- **Migrations run after the first frame**, because they are CPU-heavy and the
  user is already looking at the app.

## Two runtime flows

### Adding an item from a file

```mermaid
sequenceDiagram
  participant U as user
  participant App as app screen
  participant Pipe as ItemImportPipeline
  participant Scan as DuplicateScan
  participant Proc as ItemProcessingRunner
  participant W as worker isolate
  participant Store as ItemStore

  U->>App: picks a file
  App->>Pipe: importFile(path, kind)
  Pipe->>Pipe: copy to app storage, hash it
  Pipe->>Scan: already have this?
  alt duplicate
    Scan-->>App: DuplicateItemSheet — open, add anyway, cancel
  end
  Pipe->>Proc: process(file, kind)
  Proc->>W: the app's background parser
  W-->>Proc: ProcessedMetadata, or NeedsRootIsolate
  opt plugin-bound parse
    Proc->>App: the app's root-isolate continuation
  end
  Proc-->>Pipe: title, subtitle, cover, extra fields
  Pipe->>Store: persist
  Pipe-->>App: ItemImportSuccess
```

The pipeline never parses anything. It copies, hashes, de-duplicates,
schedules and persists; the parse is the app's function, running on carina's
isolate pool.

### Browsing a remote catalogue

```mermaid
sequenceDiagram
  participant U as user
  participant Page as CatalogPage
  participant Front as CatalogFrontPageController
  participant Src as CatalogSource (app's)
  participant Rec as capability record

  U->>Page: opens a catalogue
  Page->>Rec: what do we know about this source?
  Page->>Front: open(sourceUrl, record)
  Front->>Src: fetch(root)
  Src-->>Front: feed
  alt the root lists items
    Front-->>Page: show them
  else the root lists shelves
    Front->>Src: fetch(each way in) until items appear
    Front->>Rec: remember the way in that worked
  end
  Page->>Src: fetch(page 2…) as the user scrolls
  Src-->>Rec: what this response proved — languages, dialect
```

The record is why a catalogue is fast on the second open: the discovery walk
happens once, not every time.

## Three apps on the same framework

**fablum** is a book reader: EPUB, PDF and audiobooks, an OPDS catalogue,
CarPlay and Android Auto. It is where carina came from, so it uses every
facet.

**komiro** is a comics reader: CBZ and DiViNa alongside EPUB and PDF, with a
page dock built on carina's fisheye lens. It takes everything except
`guidance` — its spotlight onboarding predates carina's lesson engine, and
replacing it would be a rewrite rather than a migration. Its `main.dart` is 19
lines.

**Mise** does not exist. It is here because the two readers are too similar to
show the framework's range: a recipe app whose items are *not files*.

- A recipe the user typed has an id, a title, a subtitle, a photo, a kind and
  two timestamps — all seven `CarinaItem` members — and no bytes on disk.
  `ItemKind` with no extensions and no magic bytes is a normal kind.
- Its catalogue is a community JSON index, not OPDS: three methods on
  `CatalogSource`, and the trail, filters, search, paging and owned-row
  marking all work unchanged. The `opds` facet is never imported, so `xml` is
  never linked.
- Importing from a URL is a processor that reads schema.org JSON-LD out of a
  page. The duplicate scan and the pipeline do not change.
- It has no viewer (it ships its own step-by-step cooking screen) and sells
  nothing, so neither facet is imported.

| Facet | fablum | komiro | Mise |
|---|:--:|:--:|:--:|
| bootstrap, design_system, layout, l10n, utils, services | yes | yes | yes |
| items, collection, images, acquisition, catalog, help, debug | yes | yes | yes |
| observability | yes | yes | no |
| opds | yes | yes | no |
| viewer | yes | yes | no |
| monetization | yes | yes | no |
| guidance | yes | no | yes |

## The plugin problem

Carina used to break its own opt-in rule. This section records what the
problem was, what the rule is now, and what moving the vendor plugins out
actually bought, so nobody has to rediscover any of it.

Dart tree-shaking removes unused **code**. It does not remove a **plugin**.
Flutter generates `GeneratedPluginRegistrant` from the dependency graph, not
from the import graph, so every plugin in carina's `pubspec.yaml` registers
natively inside every app that depends on carina — whether or not a single
Dart line references it. Its Android manifest entries merge in. Its
permissions merge in. Its iOS pods link. Its privacy manifest is filed.

The rule that came out of it:

> A plugin that binds a **vendor** or a **business model** ships as a separate
> package. A plugin that binds the **platform** stays in core.

The distinction is whether a reasonable app could want a different answer.
There is no single right crash reporter: Crashlytics, Sentry, Bugsnag and
"none" are all defensible, and the choice depends on the app's budget, its
privacy posture and what its team already runs. There is no single right
billing path either, and an app that sells nothing should link no billing SDK
at all. Against that, there is one right way to read the documents directory
and one right way to open a URL, so carina picks `path_provider` and
`url_launcher` and an app inherits that choice without thinking about it.

Carina shipped twelve plugins. Six of them bound a vendor or a business
model, and those six left in two packages:

| Left as | Plugins | What a consumer paid for them |
|---|---|---|
| `carina_firebase` | `firebase_core`, `firebase_crashlytics`, `firebase_performance`, `firebase_analytics`, `firebase_remote_config` | Play Services AARs, CocoaPods, privacy manifests, and a `google-services.json` made mandatory at init |
| `carina_iap` | `in_app_purchase` | the Play Billing library and StoreKit |

Six bind the platform and stay, each with the reason it is not a vendor
choice. The list is not prose: it is
`platformPlugins` in `test/pubspec_plugin_policy_test.dart`, and the reasons
below are its values.

| Plugin | Why it stays | What it merges into a consumer |
|---|---|---|
| `path_provider` | one right way to find the OS cache and documents dirs | nothing |
| `shared_preferences` | one right way to keep a handful of small settings | nothing |
| `url_launcher` | one right way to hand a URL to the platform browser | one `WebViewActivity` component |
| `connectivity_plus` | one right way to ask which interfaces are up | one `ACCESS_NETWORK_STATE` permission |
| `device_info_plus` | the Android SDK level decides which permission to ask for | nothing |
| `permission_handler` | one right way to raise the OS permission prompt | nothing |

The six that left were the ones with real cost. The six that stay merge one
permission and one component between them.

**The rule is a test, not a convention.** `test/pubspec_plugin_policy_test.dart`
resolves every direct dependency through `.dart_tool/package_config.json` and
reads its pubspec: a `flutter: plugin:` block makes it a plugin, which catches
a federated one such as `in_app_purchase` that ships no platform directory of
its own and names implementation packages instead. A plugin that is not on the
list fails the suite with the package, the platforms it registers on, and the
rule above. The list is pinned both ways — every entry must still be a
dependency — so it cannot rot into a graveyard of reasons for plugins nobody
ships.

**What it bought.** The reference app in `example/`, built twice as a release
APK for `android-arm64`: once at the commit before the split, once after it.

| | before | after | change |
|---|---:|---:|---:|
| APK | 24,061,566 B | 23,409,691 B | −651,875 B (−2.7%) |
| `classes.dex`, uncompressed | 2,787,592 B | 1,496,748 B | −1,290,844 B (−46%) |
| `lib/arm64-v8a/libapp.so` | 7,209,904 B | 7,275,440 B | +65,536 B (+0.9%) |

The dex column is the real number: that 1.23 MiB of Java and Kotlin is the
Firebase and Play Services classes leaving the binary. The APK shrinks by
less because dex compresses well. `libapp.so` grows by 65,536 bytes, which is
four 16 KiB pages — one padding step of an arm64 load segment, and so the
smallest growth two APK measurements can resolve. Phase 2's mapping layer,
where `PurchaseStore` speaks carina's own types rather than the plugin's, is
what that step is paying for; its real size is bounded by the figure rather
than equal to it.

Five permissions left the merged Android manifest with Firebase:

```
android.permission.ACCESS_ADSERVICES_AD_ID
android.permission.ACCESS_ADSERVICES_ATTRIBUTION
android.permission.WAKE_LOCK
com.google.android.gms.permission.AD_ID
com.google.android.finsky.permission.BIND_GET_INSTALL_REFERRER_SERVICE
```

Those are the example app's numbers, and the example app adds no adapter.
Both migrated apps do add `carina_firebase`, which depends on
`firebase_analytics`, so both still strip `com.google.android.gms.permission.AD_ID`
and `android.permission.ACCESS_ADSERVICES_AD_ID` in their own manifests and
still turn `firebase_analytics_collection_enabled` off. The split changed who
chooses Firebase, not what Firebase merges into an app that chose it. The
example app keeps `com.android.vending.BILLING`, because it sells a lifetime
unlock and adds `carina_iap` on purpose; an app that sells nothing now links
no billing SDK at all.

Pure-Dart dependencies were never the problem and stay: `intl`, `logger`,
`image`, `crypto`, `http`, `path`, `xml`, `sqflite_common`,
`flutter_localized_locales`. None of them register natively, and unused ones
are tree-shaken away.

## The package layout that shipped

![The package layout that shipped: a core holding the interfaces and six platform plugins, with two adapter packages and two build-time tools beside it](carina-target-packages.svg)


Four packages sit beside `carina` in this repo. Two are adapters an app adds
when it wants what they bind: `carina_firebase` implements the four
observability interfaces, `carina_iap` implements `PurchaseStore`. Two are
build-time tools that never link into an app at all: `carina_cli` and
`carina_shots`.

Everything else stayed in the core, including the paywall, the entitlement and
the purchase state machine — `carina_iap` is the store call and the type
mapping, nothing more. See
[../04-development/dependencies.md](../04-development/dependencies.md) for
each package's own graph and its licences.

## Rules for changing carina

1. **No domain vocabulary in `lib/src/`.** No `Book`, no `Page`, no `Recipe`.
   If a concept cannot be expressed as an item, a kind, an entry or a
   position, it belongs in the app.
2. **No format knowledge.** Carina stores and hashes a file; the app's
   processor is the only thing that opens it.
3. **A facet imports downward only.** Surfaces may use the domain and the
   chassis. The chassis may use the foundation. Nothing imports upward, and no
   surface imports another surface. `test/*/..._facet_boundary_test.dart`
   enforces this per facet.
4. **No vendor plugin in the core.** A plugin that binds a vendor or a
   business model ships as a separate package; a plugin that binds the
   platform goes on the list in `test/pubspec_plugin_policy_test.dart` with
   its reason. See [the plugin problem](#the-plugin-problem).
5. **A seam over a fork.** When an app needs different behaviour, add a
   parameter or an interface. Both migrated apps found roughly a dozen of
   these; every one became a constructor argument rather than a copy of the
   widget.
6. **A published seam takes a class, never a record.** A seam an app
   implements or constructs takes a `final class` with a `const` constructor
   and named parameters, so carina can add an optional field without a
   consumer edit and a consumer can leave out the fields it does not care
   about. A record carina builds and an app only reads goes on the list in
   `test/package/published_records_test.dart` with the reason it is carina's
   to widen. Any other record the published trees declare — `lib/`,
   `packages/carina_firebase/lib` and `packages/carina_iap/lib` — fails that suite: a typedef
   with a record anywhere in it, or a record answered by a member of an
   interface, a mixin or an `abstract final class`.

## Related pages

- [package-layout.md](package-layout.md) — where files go, and which phase
  owns which directory
- [bootstrap.md](bootstrap.md) — the chassis in detail
- [item-contract.md](item-contract.md) and [item-store.md](item-store.md) —
  the domain layer
- [catalog.md](catalog.md), [acquisition.md](acquisition.md),
  [viewer.md](viewer.md), [monetization.md](monetization.md),
  [guidance.md](guidance.md), [help.md](help.md) — one page per surface
- [../04-development/migrating-an-existing-app.md](../04-development/migrating-an-existing-app.md)
  — moving an app that already ships onto carina
