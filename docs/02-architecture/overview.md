# Architecture

What carina is, what an app brings, and where the line between them runs.
[package-layout.md](package-layout.md) says where files go; this page says why
the shape is what it is.

## 1. The one-sentence version

Carina is the part of an app that is the same in every app: the boot sequence,
the design system, the adaptive layout, a generic item/collection domain, and
a set of surfaces over it. An app brings its nouns, its parsers, its words and
its platform choices. Nothing in carina knows what a book, a page or a recipe
is.

```mermaid
graph LR
  APP["<b>the app</b> — fablum · komiro · Mise<br/><br/>nouns: Book · Chapter · Recipe<br/>parsers: EPUB · CBZ · schema.org<br/>words: its own ARB files<br/>platform: which plugins ship"]
  CAR["<b>carina</b><br/><br/>bootstrap · design system<br/>item / collection<br/>surfaces"]
  APP -->|"fills seams"| CAR
  CAR -->|"calls back"| APP
```

The arrow that matters is the one that does not exist: carina never imports an
app, and carina never names an app's vocabulary.

## 2. Four invariants

1. **No domain vocabulary.** Carina's types are `CarinaItem`, `ItemKind`,
   `CatalogEntry`, `ViewerPosition`. There is no `Book`, no `Page`, no
   `Author`. A test (`test/package/no_flureadium_import_test.dart` and the
   facet-boundary suites) fails if one appears.
2. **No format knowledge.** Carina stores a file, hashes it and asks the app
   what it is. Every parser is the app's, registered as a processor.
3. **Opt-in by import.** A facet an app never imports contributes no Dart code
   to its binary. Measured, not asserted: a build with every facet produces a
   7,209,904-byte `libapp.so`, the minimal one 3,998,640.
4. **No plugin in the core.** See §4 — this is the invariant the current
   version violates, and §9 is how it gets fixed.

## 3. The layer map

Facets sit in four tiers. A tier may depend downward, never upward, and never
sideways across the top tier.

```mermaid
graph TB
  subgraph T4["surfaces — what a user touches"]
    catalog["catalog"]
    collection["collection"]
    viewer["viewer"]
    acquisition["acquisition"]
    monetization["monetization"]
    guidance["guidance"]
    help["help"]
    debug["debug"]
  end
  subgraph T3["domain — what an app's things are"]
    items["items"]
    images["images"]
  end
  subgraph T2["chassis — how an app starts and looks"]
    bootstrap["bootstrap"]
    design_system["design_system"]
    layout["layout"]
    l10n["l10n"]
  end
  subgraph T1["foundation — no Flutter widgets"]
    utils["utils"]
    services["services"]
    observability["observability"]
  end
  subgraph SAT["satellites — separate packages"]
    opds["opds: one CatalogSource dialect"]
    fb["observability_firebase: four adapters"]
  end

  T4 --> T3
  T4 --> T2
  T3 --> T2
  T2 --> T1
  opds -.implements.-> catalog
  fb -.implements.-> observability
```

`lib/carina.dart` exports the chassis only — eight files, all of
`src/bootstrap/`. Everything else is reached through its own barrel, which is
what makes invariant 3 mechanical rather than aspirational.

| Barrel | Holds | Pulls in |
|---|---|---|
| `carina.dart` | `runCarina`, `CarinaConfig`, `CarinaSlots`, registrations, migrations | the chassis, nothing else |
| `design_system.dart` | 19 components, 6 theme tables, `CarinaTheme` | — |
| `layout.dart` | `AdaptiveLayout`, orientation lock | — |
| `l10n.dart` | `CarinaLocalizations` (51 locales), `LocaleNotifier` | `intl` |
| `utils.dart` | `CarinaLogger`, `LogSink`, `StringSimilarity`, locale resolution | `logger` |
| `services.dart` | HTTP, connectivity, theme preference, external links | plugins today |
| `observability.dart` | four ports + the registry | — |
| `items.dart` | `CarinaItem`, `ItemKind`, `ItemStore`, progress | `sqflite_common` |
| `images.dart` | decode ceiling, disk cache, JPEG re-encode | `image`, `crypto` |
| `collection.dart` | grid, cards, sort, filter, chrome | — |
| `catalog.dart` | remote browse: trail, filters, search, paging | — |
| `acquisition.dart` | download, import pipeline, duplicate scan, isolate pool | — |
| `viewer.dart` | chrome, page dock, progress tracking | — |
| `monetization.dart` | entitlement, paywall, purchase service | `in_app_purchase` today |
| `guidance.dart` | lessons, ledger, engine, presenters | — |
| `help.dart` | hub, FAQ, search | — |
| `debug.dart` | overlay, actions, shake trigger | — |
| `opds.dart` | Atom/OPDS dialect | `xml` |
| `observability_firebase.dart` | Crashlytics, Performance, Analytics, Remote Config | five Firebase plugins |

## 4. The dependency rule, and where it is broken today

Dart tree-shaking removes **code**. It does not remove a **plugin**.

A Flutter plugin registers itself natively through `GeneratedPluginRegistrant`,
which is generated from the dependency graph, not from the import graph. So a
plugin in carina's `pubspec.yaml` lands in every consumer's binary even if no
Dart line references it: its Android manifest entries merge, its permissions
merge, its iOS pods link, its privacy manifest is filed.

That is a different thing from "pure Dart that tree-shakes", and the current
dependency list mixes the two:

| Dependency | Kind | Reaches every consumer? | Used by |
|---|---|---|---|
| `intl`, `logger`, `image`, `crypto`, `http`, `path`, `xml`, `sqflite_common` | pure Dart | no — tree-shaken | l10n, utils, images, catalog, items |
| `flutter_localized_locales` | pure Dart | no | l10n |
| `path_provider` | **plugin** | **yes** | images (2 files) |
| `shared_preferences` | **plugin** | **yes** | theme, sort, guidance, entitlement (6) |
| `url_launcher` | **plugin** | **yes** | help, catalog links (7) |
| `connectivity_plus` | **plugin** | **yes** | services (1) |
| `device_info_plus` | **plugin** | **yes** | acquisition permission (1) |
| `permission_handler` | **plugin** | **yes** | acquisition permission (1) |
| `in_app_purchase` | **plugin** | **yes** | monetization (3) |
| `firebase_core` + 4 | **plugin** | **yes** | `observability_firebase` only (5 files) |

The Firebase row is the worst of them and the reason this section exists.
`firebase_analytics` drags `play-services-ads-identifier` in, which puts
`com.google.android.gms.permission.AD_ID` and
`android.permission.ACCESS_ADSERVICES_AD_ID` into the merged manifest and
`GoogleAdsOnDeviceConversion` into the iOS binary. A reading app that collects
nothing then has to file an advertising identifier with two stores, or strip
the permissions by hand — which is what both migrated apps do today
(`AndroidManifest.xml` overrides plus `firebase_analytics_collection_enabled`
off). That is a workaround in every consumer for a decision carina made.

**The rule, stated properly:**

> Carina's core may depend on Flutter and on pure-Dart packages. It may not
> depend on a single plugin. Every capability that needs one is a port in the
> core and an adapter in a satellite package the app chooses.

The core already has the ports — `CrashReporter`, `PerformanceMonitor`,
`AnalyticsService`, `RemoteConfigService`, `PurchaseStore`, `ItemStore`,
`CatalogSource`, `LogSink`. The mistake was shipping some adapters inside the
core rather than beside it.

## 5. Target package shape

```mermaid
graph TB
  subgraph core["carina — zero plugins"]
    direction TB
    chassis["bootstrap · design_system · layout · l10n"]
    domain["items · collection · images · acquisition · viewer"]
    surfaces["catalog · monetization · guidance · help · debug"]
    ports["ports<br/>CrashReporter · PerformanceMonitor · AnalyticsService<br/>RemoteConfigService · PurchaseStore · ItemStore · CatalogSource<br/>KeyValueStore* · FileSystemPaths* · LinkLauncher*"]
  end
  subgraph sat["satellites — one plugin concern each"]
    direction LR
    cfb["carina_firebase<br/>crashlytics · performance<br/>analytics · remote_config"]
    ciap["carina_iap<br/>in_app_purchase"]
    cplat["carina_platform<br/>path_provider · shared_preferences<br/>url_launcher · connectivity_plus"]
    cfiles["carina_files<br/>permission_handler<br/>device_info_plus"]
    copds["carina_opds<br/>pure Dart, split for symmetry"]
  end
  subgraph tools["tools — already separate"]
    direction LR
    cli["carina_cli"]
    shots["carina_shots"]
  end
  sat -->|"implement ports"| core
  cli -. "scaffolds and checks" .-> core
```

`*` marks the three ports that do not exist yet.

Four satellites, each one plugin concern, each optional. An app that wants
crash reporting adds `carina_firebase`; one that wants Sentry writes forty
lines against the same four ports and adds nothing. An app with no purchases
never links a billing SDK. A kiosk app with no network never links
connectivity.

`carina new` wires `carina_platform` by default, so the generated app still
runs with no thought required — the difference is that the dependency is in
the *app's* pubspec, where its owner can see it and drop it.

Three ports do not exist yet and are the work this implies: `KeyValueStore`
(behind the six `shared_preferences` call sites), `FileSystemPaths` (behind
the two `path_provider` ones) and `LinkLauncher` (behind the seven
`url_launcher` ones). Each is two methods.

## 6. Boot

```mermaid
sequenceDiagram
  participant M as main.dart
  participant R as runCarina
  participant Reg as CarinaRegistry
  participant App as CarinaApp
  participant Slots as app slots

  M->>R: runCarina(config)
  R->>R: CarinaWidgetsBinding.ensureInitialized()
  R->>R: install PlatformDispatcher.onError + FlutterError.onError
  R->>Reg: register(config.services)
  Note over Reg: one at a time, rollback on failure,<br/>a failed one reported not thrown
  R->>App: runApp(CarinaApp(config))
  App->>Slots: splash
  par floor
    App->>App: splashMinimumDuration
  and readiness
    App->>Slots: config.onReady()
    Note over App: a throw here is logged and reported,<br/>never left on the splash
  end
  App->>Slots: home
  App->>App: post-frame: CarinaStartupMigrations.runPending()
```

Three properties worth naming: registrations roll back as a unit so a half-
registered app cannot run; the splash clears on a floor **and** readiness, so a
fast device still shows the brand and a slow one is not cut off; migrations run
after the first frame, because they are CPU-heavy and the user is watching.

## 7. The seams an app fills

| Seam | Type | What the app supplies | Required |
|---|---|---|---|
| Identity | `CarinaConfig.appId/appName` | its own | yes |
| Screens | `CarinaSlots` | `home`, `splash`, `errorSurface`, optional `paywall`, `guidanceOverlay` | yes |
| Services | `List<CarinaRegistration>` | what must be live before the first frame, with rollback | no |
| Readiness | `onReady` / `onResumed` | database open, file scan | no |
| Migrations | `List<CarinaMigration>` | one-shot passes, with an `alreadyRan` probe for installs that ran them before carina | no |
| Items | `CarinaItem` | seven getters on its own model — no adapter, no base class | per facet |
| Kinds | `ItemKindRegistry` | its formats, their extensions, MIME types, magic bytes | per facet |
| Storage | `ItemStore` | usually `SqfliteItemStore` with the app's factory | per facet |
| Parsers | `ItemProcessorRegistry` | one background pass per kind, plus a root-isolate continuation for anything plugin-bound | per facet |
| Remote | `CatalogSource` | `fetch`, `probe`, `search` — OPDS is one implementation | per facet |
| Entitlement | `CarinaEntitlement` | what "unlocked" means, and its storage key | per facet |
| Purchases | `PurchaseStore` | the store adapter | per facet |
| Observability | four ports | the backend, or nothing | no |
| Guidance | `List<GuidanceLesson>`, `GuidanceSurface` | what is worth teaching, and the budget | per facet |
| Help | `HelpContent` | every word | per facet |
| Debug | `CarinaDebugAction`, `debugTriggers` | what the overlay can do, and what opens it | no |

"Per facet" means: required if you import that facet, absent otherwise.

## 8. Three apps

### fablum — books, the donor

```mermaid
graph LR
  subgraph F["fablum"]
    FB["Book implements CarinaItem"]
    FP["EPUB / PDF / audiobook<br/>via flureadium"]
    FC["BookCatalogSource<br/>over OpdsCatalogSource"]
    FE["BookLimitEntitlement<br/>5 free, lifetime unlock"]
    FG["3 earned lessons"]
  end
  subgraph C["carina facets"]
    direction TB
    c1["items · collection · acquisition"]
    c2["catalog + opds"]
    c3["viewer · images"]
    c4["monetization · guidance · help · debug"]
    c5["design_system · layout · l10n · services · observability"]
  end
  FB --> c1
  FP --> c1
  FC --> c2
  FE --> c4
  FG --> c4
  F --> c3
  F --> c5
```

Every facet, which is expected: carina was extracted from it. The interesting
part is what fablum kept — the readers, the format handling, the library model,
the CarPlay and Android Auto surfaces — and that none of it needed a carina
concept to exist.

### komiro — comics, the second consumer

```mermaid
graph LR
  subgraph K["komiro"]
    KB["Book implements CarinaItem"]
    KP["CBZ / DiViNa / EPUB / PDF"]
    KD["CbzPageDock<br/>over carina's page-dock math"]
    KU["UnlockService<br/>premium_unlocked"]
    KO["own spotlight onboarding"]
  end
  subgraph C["carina facets"]
    c1["items · collection · acquisition"]
    c2["catalog + opds"]
    c3["viewer · images"]
    c4["monetization · help · debug"]
    c5["design_system · layout · l10n · services · observability"]
  end
  KB --> c1
  KP --> c1
  KD --> c3
  KU --> c4
  K --> c2
  K --> c5
```

Komiro takes everything except `guidance`: its spotlight onboarding predates
carina's lesson engine and swapping it is a rewrite, not a migration. That is
the facet model working — one facet declined, nothing else disturbed. Its
`main.dart` is nineteen lines.

### Mise — a recipe app that does not exist

The useful example is the one that stresses the framework where the two
readers do not.

```mermaid
graph LR
  subgraph M["Mise"]
    MR["Recipe implements CarinaItem<br/>no file at all"]
    MK["kinds: dish · bake · drink<br/>no extensions, no magic bytes"]
    MS["CommunityIndexSource<br/>JSON, not OPDS"]
    MI["ImportedPage processor<br/>schema.org from a URL"]
    MP["StepPlayer — its own"]
  end
  subgraph C["carina facets"]
    c1["items · collection"]
    c2["catalog"]
    c3["acquisition · images"]
    c4["guidance · help"]
    c5["design_system · layout · l10n · services"]
  end
  MR --> c1
  MK --> c1
  MS --> c2
  MI --> c3
  M --> c4
  M --> c5
  MP -. declines .-> c2
```

What it shows:

- **Items need not be files.** `CarinaItem` asks for seven things: `id`,
  `title`, `subtitle`, `cover`, `kind`, `addedAt` and `openedAt`. A recipe the
  user typed has all seven and no bytes on disk. `ItemKind` with empty
  `extensions` and no `magicBytes` is a first-class kind.
- **A catalog need not be OPDS.** `CommunityIndexSource implements
  CatalogSource` over a JSON index. The trail, the filters, the search box,
  the paging and the owned-row marking are carina's; the three methods are the
  app's. `opds` is never imported, so neither is `xml`.
- **Acquisition without a download.** Importing from a URL is a processor that
  reads schema.org JSON-LD out of a page; the duplicate scan, the admission
  check and the pipeline are unchanged.
- **No viewer, no monetization.** Mise cooks with its own step player and sells
  nothing. Neither facet is imported, so no billing SDK is linked — which is
  only true once §5 lands.
- **Guidance with no reader.** Two earned lessons: "press and hold a card to
  add it to a shopping list" and "tap the timer in a step". The engine does not
  know what a step is; it knows a surface, a budget and a trigger.

### What each app opts into

| Facet | fablum | komiro | Mise |
|---|:--:|:--:|:--:|
| design_system · layout · l10n · utils · services | ● | ● | ● |
| observability | ● | ● | ○ |
| items · collection | ● | ● | ● |
| images | ● | ● | ● |
| acquisition | ● | ● | ● |
| catalog | ● | ● | ● |
| opds | ● | ● | ○ |
| viewer | ● | ● | ○ |
| monetization | ● | ● | ○ |
| guidance | ● | ○ | ● |
| help | ● | ● | ● |
| debug | ● | ● | ● |

● imported ○ not imported

## 9. Getting from here to §5

Ordered by what it buys, and each step is independently shippable.

1. **`carina_firebase`.** Move `lib/observability_firebase.dart` and
   `lib/src/observability/firebase/` into their own package; drop five plugins
   from the core. Both apps change one dependency line and one import. Ends the
   ad-identifier workaround. Tracked as `carina-nt8`.
2. **`carina_iap`.** `CarinaPurchaseService`'s `PurchaseStore` adapter moves
   out; the paywall, the entitlement and the state machine stay. An app with no
   purchases stops linking a billing SDK.
3. **Three ports, one satellite.** `KeyValueStore`, `FileSystemPaths` and
   `LinkLauncher` land in the core with their adapters in `carina_platform`,
   taking `shared_preferences`, `path_provider` and `url_launcher` out. This is
   the largest step — fourteen call sites — and the one that makes the rule
   true rather than nearly true.
4. **`carina_files`.** `permission_handler` and `device_info_plus` follow, out
   of `acquisition/storage_permission.dart`.
5. **Assert it.** A test over `pubspec.yaml` that fails when a dependency has
   an `android/` or `ios/` directory — the mechanical definition of a plugin.
   Without that test, step 1 is undone by the first convenient import.

Until step 5 exists, this page is the only thing holding the line, and a page
has never stopped anyone.
