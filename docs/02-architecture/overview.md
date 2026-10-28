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
- [Target package layout](#target-package-layout)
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
3. **Dashed arrows are adapters.** `opds` and `observability_firebase`
   implement interfaces the core declares. They are the model for every
   backend: if you want Sentry instead of Crashlytics, you write the four
   methods and the core never notices.

## What you write, and what you get

This is the reference app's entire `main.dart` — the real file, at
`example/lib/main.dart`:

```dart
final CarinaConfig appConfig = CarinaConfig(
  appId: 'dev.madbunnies.carinaexample',
  appName: 'Carina Garden',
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

void main() => runCarina(appConfig);
```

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
| `OpdsEntryDialect` | `opds` | how one catalogue's quirks are read | standard, Gutenberg |
| `ViewerNavigator` | `viewer` | where "page 4 of 9" comes from | none |
| `CarinaEntitlement` | `monetization` | what "unlocked" means | `StoredEntitlement` |
| `PurchaseStore` | `monetization` | the store transaction | `CarinaPurchaseService`'s default |
| `CrashReporter` | `observability` | crash reporting | `FirebaseCrashReporter` |
| `PerformanceMonitor` | `observability` | traces | `FirebasePerformanceMonitor` |
| `AnalyticsService` | `observability` | events | `FirebaseAnalyticsService` |
| `RemoteConfigService` | `observability` | remote flags | `FirebaseRemoteConfigService` |
| `LogSink` | `utils` | where warnings and errors go beyond the console | `CrashReporterLogSink` |
| `GuidancePresenter` | `guidance` | how a lesson is drawn | inline note, spotlight |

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
- **Registration is all-or-nothing**, so an app cannot run half-configured.
  Each `CarinaRegistration` carries a `rollback`.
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

Carina currently breaks its own opt-in rule, and this section exists so nobody
has to rediscover why.

Dart tree-shaking removes unused **code**. It does not remove a **plugin**.
Flutter generates `GeneratedPluginRegistrant` from the dependency graph, not
from the import graph, so every plugin in carina's `pubspec.yaml` registers
natively inside every app that depends on carina — whether or not a single
Dart line references it. Its Android manifest entries merge in. Its
permissions merge in. Its iOS pods link. Its privacy manifest is filed.

Twelve plugins are in the core today:

| Plugin | Used by | Dart files using it |
|---|---|---|
| `firebase_core`, `firebase_crashlytics`, `firebase_performance`, `firebase_analytics`, `firebase_remote_config` | the Firebase observability adapters | 5 |
| `in_app_purchase` | monetization | 3 |
| `url_launcher` | help and catalog links | 7 |
| `shared_preferences` | theme, sort, guidance, entitlement | 6 |
| `path_provider` | image cache | 2 |
| `connectivity_plus` | connectivity service | 1 |
| `device_info_plus` | storage permission | 1 |
| `permission_handler` | storage permission | 1 |

The worst of these is `firebase_analytics`. It pulls in
`play-services-ads-identifier`, which puts `AD_ID` and `ACCESS_ADSERVICES_AD_ID`
into the merged Android manifest and `GoogleAdsOnDeviceConversion` into the iOS
binary. A reading app that collects nothing then has to declare an advertising
identifier to two app stores, or strip the permissions by hand — which is what
both migrated apps do today, with manifest overrides and
`firebase_analytics_collection_enabled` turned off. That is a workaround in
every consumer for a decision carina made.

The rule, stated so it can be enforced:

> Carina's core may depend on Flutter and on pure-Dart packages. It may not
> depend on a plugin. Any capability that needs one is an interface in the
> core and an implementation in a separate package the app chooses.

Pure-Dart dependencies are fine and stay: `intl`, `logger`, `image`, `crypto`,
`http`, `path`, `xml`, `sqflite_common`, `flutter_localized_locales`. None of
them register natively, and unused ones are tree-shaken away.

## Target package layout

![Target package layout: a plugin-free core holding the interfaces, with five adapter packages below it and the two build-time tools beside them](carina-target-packages.svg)


The three starred interfaces do not exist yet. Each is two methods:
`KeyValueStore` has 6 call sites to move behind it, `LinkLauncher` 7, and
`FileSystemPaths` 2.

**Migration order.** Each step ships on its own:

1. `carina_firebase` — moves five plugins out, ends the manifest workaround in
   both apps. Each app changes one dependency line and one import.
2. `carina_iap` — moves the billing SDK out. The paywall, the entitlement and
   the purchase state machine stay in the core.
3. `KeyValueStore`, `FileSystemPaths` and `LinkLauncher`, with
   `carina_platform` behind them. Fifteen call sites; the largest step.
4. `carina_files` — permissions and device info out of
   `acquisition/storage_permission.dart`.
5. **A test that fails when a dependency ships an `android/` or `ios/`
   directory.** This is the step that makes the rule stick. Without it, the
   first convenient import undoes step 1.

Tracked as `carina-nt8`.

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
4. **No plugin in the core.** See [the plugin problem](#the-plugin-problem).
5. **A seam over a fork.** When an app needs different behaviour, add a
   parameter or an interface. Both migrated apps found roughly a dozen of
   these; every one became a constructor argument rather than a copy of the
   widget.
6. **Published API is forever.** A record type on a seam cannot gain a field;
   a `final class` with named optional parameters can. Prefer the class.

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
