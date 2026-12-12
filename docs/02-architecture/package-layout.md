# Package layout

Where carina's source, public surface, tests and docs live. Read this before
deciding where a new file goes.

## Source layout

```
carina/                      # the repo: a pub workspace, not a package
├── pubspec.yaml             # workspace root: lists the Flutter packages
├── packages/
│   ├── carina/
│   │   ├── lib/
│   │   │   ├── carina.dart  # root library: bootstrap and the override surface
│   │   │   ├── <facet>.dart # one public import path per facet — the barrel
│   │   │   └── src/<facet>/ # implementation, one concern per file
│   │   ├── test/
│   │   │   ├── package/     # package-level invariants
│   │   │   ├── helpers/     # shared test harness, one helper per file
│   │   │   └── <facet>/     # mirrors lib/src/<facet>/
│   │   └── example/         # the reference app
│   ├── carina_cli           # the `carina` command
│   ├── carina_shots         # store-asset capture
│   ├── carina_firebase      # the Firebase observability adapters
│   └── carina_iap           # the `in_app_purchase` store adapter
├── docs/                    # numbered sections, one page per subsystem
└── tool/                    # doc tooling
```

The repo root is a pub workspace, not a package. Every package lives under
`packages/` and is published on its own, from its own directory. The Flutter
packages (`carina`, `carina_shots`, `carina_firebase` and `carina_iap`)
resolve together from the root `pubspec.yaml`, so a sibling's
`carina: ^0.1.0` means this checkout's `packages/carina`. Two packages
resolve on their own. `carina_cli` needs a newer `test_api` than Flutter's
`flutter_test` pins, and one workspace lockfile cannot hold both.
`packages/carina/example` ships inside carina's archive, and a pubspec with
`resolution: workspace` cannot resolve from a pub cache; its
`pubspec_overrides.yaml` points it at the checkout instead. Nothing under
`lib/` imports any of the siblings.

Three rules follow from that shape:

1. **Implementation lives under `lib/src/<facet>/`.** Nothing there is imported
   by a consuming app.
2. **The barrel is the public surface.** A symbol is public exactly when
   `lib/<facet>.dart` exports it. An app writes
   `import 'package:carina/design_system.dart';` and never reaches past it.
3. **`lib/src/**` is excluded from the API docs** by `dartdoc_options.yaml`, so
   what pub.dev renders is what the barrels export, and nothing else.

A barrel exports only its own facet's files. No barrel re-exports another
barrel: two import paths for one symbol is how an app ends up with an
`ambiguous_import` it did not cause.

## Facets

Eighteen files in `lib/`: the root library and seventeen facet barrels. Each
one is reserved up front so that phases landing in parallel cannot invent two
import paths for the same subsystem.

| Barrel | Holds | Filled by |
|---|---|---|
| `lib/carina.dart` | Bootstrap entry point and the override surface | Phase 13 |
| `lib/design_system.dart` | Tokens, theme, and the components built on them | Phases 3, 8, 9 |
| `lib/layout.dart` | Breakpoints and adaptive scaffolding | Phase 10 |
| `lib/utils.dart` | [Standalone utility functions](utils.md), one per file | Phase 4 |
| `lib/images.dart` | [Image loading, caching and colour extraction](image-pipeline.md) | Phase 5 |
| `lib/observability.dart` | [Service registry, guarded bootstrap, log sink](observability.md) | Phase 6 |
| `lib/services.dart` | [Connectivity, HTTP, theme, locale, external links](services.md) | Phase 7 |
| `lib/l10n.dart` | Localization delegate and supported locales | Phase 11 |
| `lib/debug.dart` | In-app debug overlay | Phase 12 |
| `lib/items.dart` | Item contract, kind registry, store, progress | Phases 14, 15, 20 |
| `lib/collection.dart` | Item cards, collection view, collection chrome | Phases 16, 17, 18 |
| `lib/acquisition.dart` | [The processor seam and the import pipeline](acquisition.md), plus the download runner | Phase 19 |
| `lib/catalog.dart` | Remote catalog contract, state and chrome | Phase 21 |
| `lib/opds.dart` | OPDS dialect of the catalog contract | Phase 22 |
| `lib/viewer.dart` | [Viewer chrome with an app-supplied renderer](viewer.md) | Phase 23 |
| `lib/monetization.dart` | [Entitlement predicate and paywall surfaces](monetization.md) | Phase 24 |
| `lib/guidance.dart` | Guidance engine and its renderers | Phase 25 |
| `lib/help.dart` | [Help hub and FAQ, with app-supplied content](help.md) | Phase 26 |

Three notes a later phase needs:

- `lib/l10n.dart` is a file; Phase 11 also creates the directory `lib/l10n/`
  for ARB sources and generated localizations. A file beside a directory of the
  same name is legal Dart — the barrel exports the generated delegate from
  inside the directory.
- `lib/services.dart` is a facet, not a horizontal layer. `lib/src/services/`
  holds named cross-cutting contracts, each in its own file under its own
  domain name. It must never become a catch-all.
- `packages/carina_firebase/` and `packages/carina_iap/` are sibling packages
  rather than two more barrels here. A barrel is an import boundary, and the
  six plugins these two carry register natively in every app that depends on
  the package declaring them — see
  [overview.md § The plugin problem](overview.md#the-plugin-problem).

## Test layout

`test/` mirrors `lib/src/`: `lib/src/items/item_store.dart` is tested by
`test/items/item_store_test.dart`.

`test/package/` is the first exception, and deliberately so. It holds rules
about the package as a whole rather than about one facet —
`no_flureadium_import_test.dart` scans every file under `lib/` and the pubspec,
and `published_records_test.dart` scans `lib/`, `packages/carina_firebase/lib`
and `packages/carina_iap/lib` for a record on a seam an app implements or
constructs, so neither belongs to a facet and both would be arbitrary beside
any of them.

`test/helpers/` is the second. It holds the shared test harness — one helper
per file, each proved either by its own test beside it or by the suites that
use it. It is not a horizontal layer under invariant 3 below, because nothing
it contains ships. [`docs/05-testing/test-harness.md`](../05-testing/test-harness.md)
is the page that governs it, including carina's mock-generation rule.

## Placement invariants

1. **No `package:flureadium` anywhere in `lib/`.** flureadium is LGPL-3.0 and
   Dart links statically, so an LGPL node in carina's graph propagates copyleft
   to every consuming app. Where a reading capability is needed, carina declares
   a contract and the application supplies the implementation.
   `test/package/no_flureadium_import_test.dart` enforces it on every run, and
   it scans for the string, so even a mention in a comment trips it.
2. **300 LOC per file.** Over the limit, split — but only when each new file
   earns its own name, its own callers or its own test, and the parent genuinely
   gets easier to read. Otherwise keep the cohesive file and write down why.
3. **No horizontal-layer folders.** `lib/src/<facet>/` groups by domain concern.
   There is no `helpers/`, no `repositories/`, no `controllers/`, and the `utils`
   facet holds only genuinely standalone functions, each in its own file.

## Where docs go

One page per subsystem, under the numbered section that fits, written by the
phase that lands the subsystem. Add the page and its row in
[`docs/README.md`](../README.md) in the same change.
