# Migrating komiro onto carina

Komiro is a shipping manga and comics reader: 1.0.0+14 on both stores, 51
locales, ~190 test files. It was the first app moved onto carina, and this page
is the record of how that went — what came out, what stayed, what carina was
missing, and the order that worked. Read it before migrating a second app; most
of the surprises below are not in the API docs, because they are not about the
API.

The short version: **60 files under `lib/` and 44 test files were deleted**,
`main.dart` went from 291 lines to 19, and the app's behaviour did not change.
The diff is 3,564 insertions against 18,350 deletions.

## The order that worked

Three stages, in this order. The order matters: steps 2 and 3 both need the
imports to already point at carina, and step 5 needs the app to boot.

1. **Inventory first, delete nothing yet.** Read carina's barrels
   (`carina.dart`, `design_system.dart`, `items.dart`, `collection.dart`,
   `acquisition.dart`, `monetization.dart`, `viewer.dart`, `debug.dart`,
   `help.dart`, `services.dart`, `utils.dart`, `images.dart`) and walk the
   app's `lib/` against them. Every file gets one of three verdicts: *delete*
   (carina exports the behaviour), *adapt* (the app keeps it and wires it to a
   named carina seam), *keep* (carina has no opinion). Write the verdicts down
   before touching anything — half of them change once the file is actually
   read.
2. **Write the ownership guard, and watch it fail.** A test that intersects the
   app's top-level declarations with carina's, with a positive control so a
   broken scanner cannot pass vacuously. Komiro's named 20+ collisions on the
   first run; it is green now and it is what stops a deleted subsystem creeping
   back in a later merge. See `komiro/test/core/carina_ownership_test.dart`.
3. **Delete and rewrite imports in one pass.** Not two. A tree that is half
   migrated does not analyse, so there is no checkpoint to stop at between
   "deleted the widget" and "renamed its 40 call sites". Komiro's pass touched
   229 files: `DS*` and `App*` both became `Carina*`.
4. **Then the bootstrap.** `main.dart` becomes `runCarina(appConfig)` and the
   config file holds what used to be policy inside `main()`. Everything the
   framework can own — error handlers, the orientation lock, the splash gate,
   the `MaterialApp`, locale resolution — leaves at this point.
5. **Then the domain seams**, one at a time, each with its own test: item
   kinds, the entitlement predicate, the import processors, the viewer chrome.
6. **Identity last.** `carina.yaml`, `carina generate`, `carina sync`,
   `carina doctor`. Doing it earlier means re-running it after every rename.
7. **The adapter packages, named in the pubspec.** Komiro reports to Firebase
   and sells a lifetime unlock, so it declares `carina_firebase` and
   `carina_iap` beside `carina`, and its bootstrap imports
   `package:carina_firebase/carina_firebase.dart` and
   `package:carina_iap/carina_iap.dart`. Neither arrives with `carina` — that
   is exactly what keeps them out of an app that wants neither — and
   `carina doctor` reports an adapter the code imports without declaring.

## What was deleted

| Area | Files | Replaced by |
|---|---|---|
| `design_system/theme/` | 6 | `CarinaTheme`, `CarinaColorScheme`, `CarinaShadowScheme`, `CarinaTypography`, `CarinaSpacing`, `CarinaRadii` |
| `design_system/components/` | 21 | `package:carina/design_system.dart`; the two cards map to `CarinaItemTile` / `CarinaItemRow` from `collection.dart` |
| `core/services/` | 6 | `package:carina/services.dart` — HTTP, connectivity, theme mode, theme preference, locale notifier, link launcher |
| `core/services/observability/` | 9 | `observability.dart` (5 contracts) + `package:carina_firebase/carina_firebase.dart` (4 adapters) |
| `core/utils/` | 4 of 5 | `CarinaLogger`, `CarinaBreakpoints`, `ImageColorCache`, `StringSimilarity` |
| `core/bindings/` | 1 | `CarinaWidgetsBinding`, which is a superset |
| `debug/` | 4 of 12 | `CarinaDebugOverlay`, `CarinaDebugActions.builtIn`, the three debug chrome widgets |
| `features/help/` | 4 | `HelpSheet.show(context, content:)` |
| purchase store, isolate worker pool, dock lens maths | 3 | `monetization.dart`, `acquisition.dart`, `viewer.dart` |
| `app/main_dependencies.dart` | 1 | nothing — callers import what they use |

Tests went with the code they pinned: 44 files deleted outright, never skipped
and never left asserting against a vendored copy. A test that still pins code
which moved into the framework is a second source of truth, which is the thing
the migration exists to remove.

Locale tooling was the one row that moved after the migration rather than
during it. `carina l10n` now covers the whole pipeline — upserting
translations, running the per-locale review, wiring iOS `.lproj` resources —
and it reads the ARB directory and the filename prefix from the app's own
`l10n.yaml`, so it points at komiro's 51 ARBs with no flag between them.
Komiro's five scripts went with the port.

One row resolved the other way, and it is worth checking in your own app
rather than assuming:

- **The release pipeline stays with the app.** Komiro's `Makefile` builds IPAs
  and app bundles per environment, injects dart-defines and verifies with
  `strings` that they landed in the binary. Carina ships nothing equivalent, so
  deleting it would have deleted capability.

## What stayed app-side, and why

The rule that decided every one of these: carina owns that a mechanism exists,
the app owns what it means.

| Stayed | Carina seam it plugs into |
|---|---|
| The format table (`epub`, `pdf`, `cbz`, `divina`) | `ItemKind` / `ItemKindRegistry` |
| `FeatureGate`, including `_freeFormats = {'epub','pdf'}` | `CarinaEntitlement` |
| The DiViNa import processor | `ItemProcessor` |
| Five debug panels and their controllers | `CarinaDebugAction`, via `CarinaConfig.debugActions` |
| The CBZ page dock's strip, ticks, scrub bubble and thumbnail pipeline | the viewer's lens maths, from `package:carina/viewer.dart` |
| The spotlight onboarding engine | nothing yet — see below |
| A language picker dial | nothing; carina exports no equivalent |

Two of those deserve a sentence each.

**The DiViNa processor stayed because it has one consumer.** EPUB, PDF and CBZ
are carina's, because both donor apps import all three. DiViNa is komiro's,
because no second app reads it. That is the extraction rule applied in the
direction people forget: a single consumer means the code does not belong in
the framework, even when it fits the framework's interface perfectly.

**The onboarding engine stayed because the swap is a rewrite.** Carina's
`guidance` facet covers the same ground, but moving `DSOnboardingStep` and
`DSOnboardingOverlay` onto `GuidanceLesson` and `GuidanceSpotlight` rewrites
three controllers and five flows. That is not an import rewrite and it does not
belong in a migration pass; komiro left it on its own bead.

## Where each seam is handed over

This one cost real time. `CarinaConfig` carries no `kinds:`, no `entitlement:`
and no `processors:` field, so an adopter who reads the config class first will
look for them and conclude the framework does not support them. It does — each
facet takes its own:

| Seam | Declared app-side as | Handed to carina by |
|---|---|---|
| Item kinds | an `ItemKindRegistry` | the facet that consumes it (store, picker, scanner) |
| Entitlement | a `CarinaEntitlement` implementation | `Monetization.fromConfig`, at the paywall |
| Import processors | `ItemProcessor` functions | the import pipeline the app builds |
| Debug actions and triggers | `CarinaConfig.debugActions` / `debugTriggers` | the shell, at boot |
| Slots, locales, services, lifecycle | `CarinaConfig` | `runCarina` |

Komiro declares the first three in the shapes carina asks for and still runs its
own import pipeline and paywall behind them. Both are true at once: the
declarations have live consumers today, and handing them to carina's pipeline is
the next migration, not this one.

## What carina was missing

Everything the migration found. None of it was worked around by keeping a komiro
copy of a carina file.

1. **Dependency floors below a shipping app's.** `permission_handler: ^11.3.1`
   and `device_info_plus: ^10.1.2` against komiro's `^12.0.1` / `^12.3.0`;
   `flutter pub get` refuses to resolve. Komiro carries two
   `dependency_overrides` as the workaround. **Open.**
2. **No key seam for an app's own onboarding.** Carina builds the FAB and app
   bar subtrees itself, so an app that spotlights them could not reach the
   widgets. Fixed in carina as `carina-ocr`: `mainFabKey`, `actionKey`,
   `forceExpanded` and `searchButtonKey` ship as optional parameters, and all
   five of komiro's onboarding steps work unchanged. **Fixed.**
3. **`CarinaEmptyState` has no third line.** The old `DSEmptyState` rendered
   title, message and a dimmer hint. Komiro joins two of them with a blank line
   now. Cosmetic, but it is a token an adopter loses. **Open.**
4. **`ItemRowCover` has no loading state.** A navigation entry whose thumbnail
   is still being prefetched draws the folder glyph instead of a spinner.
   **Open.**
5. **`CarinaItemRow` fetches network covers only through an app-supplied
   `RemoteImageCache`.** Reasonable, but a null cache silently draws generated
   art instead of the cover, with nothing at the call site to say so. **Open.**
6. **`IsolateWorkerPool` dropped the injectable `spawn`.** Komiro's pool took
   one, and its test drove a handshake-before-spawn race through it. That test
   was deleted with the file; the race is carina's to cover now. **Open.**
7. **`CoverSource` has no value equality.** Two `NetworkCover`s over the same
   URL are not `==`, so a test asserting which source an app handed over has to
   reach for `isA<…>().having(…)`. **Open.**
8. **`CarinaConfig` had no seam for an app's own debug triggers.** The shell fed
   its overlay exactly one trigger, the native shake channel, which made the
   exported `carinaShakeTrigger` unreachable from a config-driven app. Fixed in
   carina as `carina-1ho`: `debugTriggers`, a builder spread after the channel.
   Komiro adopted it and deleted its workaround, which had cost the overlay its
   coverage of the splash. **Fixed and adopted.**
9. **`CarinaRegistration.rollback` was required**, which kept rollback-less
   subsystems out of the registry. Komiro's categorization queue and CBZ
   thumbnail pipeline bring isolates up and have no teardown, so they went into
   `onReady` instead — which is where the rollback rule of the day wanted them
   anyway. The parameter is optional as of `carina-1ho` (`5e09000`), so the
   choice is now a judgement rather than a constraint. The doctrine stands:
   `services` is for subsystems that have to be live before the first frame,
   `onReady` for the rest.
   **Fixed.**
10. **Nothing in carina reads an item-kind registry an app did not hand to a
    facet.** Kinds, entitlement and processors are all declared app-side and
    passed facet by facet, so an adopter who reads `CarinaConfig` first looks
    for `kinds:` and concludes the support is missing. That is the design, not
    a defect — but it needs saying out loud, which is what the "Where each seam
    is handed over" table above does. **By design.**
11. **`carina doctor` warns about pubspec blocks that `carina sync` wrote.**
    The doctor's fix line says to delete `flutter_launcher_icons:` and
    `flutter_native_splash:` from `pubspec.yaml`; `PubspecTarget` projects both
    blocks back on the next sync. One of the two is wrong, and an adopter sees
    two warnings on an otherwise clean run. **Open.**
12. **`carina sync` wrote the app's tagline into a Windows field that holds its
    name.** `windows/runner/Runner.rc` `FileDescription` came from
    `app.description`, so komiro's `"Komiro"` became
    `"Komiro: Manga & Comics Reader"` — and komiro's identity test, which
    predates carina, failed. Flutter's own template puts the project name
    there, beside `InternalName` and `ProductName`. Fixed in carina:
    `FileDescription` now comes from `app.display_name`. An app whose name and
    description are the same word would never have noticed; one with a tagline
    hits it on the first sync. **Fixed.**

## Carrying state the app already ships

Komiro was a fresh-ish codebase; fablum, migrated next, is a shipping app with
users, and it found the part that only a shipping app can find. Carina's
defaults invent their own storage keys, which for a first adopter is a feature
and for an upgrade is a silent reset. Five knobs exist for it, all optional:

- `CollectionSortPreferences(fieldKey:, directionKey:)` — read and keep writing
  the sort keys the app already ships, instead of `carina.collection.sort.*`.
- `CarinaMigration(alreadyRan:)` — answer "this pass already ran" from the
  app's own flag, so a migration that rewrites files or rows does not run a
  second time at upgrade.
- `StoredEntitlement(key:)` — read the flag that says this customer paid from
  the key the app's released versions wrote. This is the one with teeth: left
  on carina's `carina_entitled`, every paying user reads back as un-entitled
  on the first launch after the upgrade and is asked to buy what they own.
- `GuidanceLedger(offeredPrefix:, shownPrefix:, retiredPrefix:)` and
  `GuidanceProgressTracker(counterPrefix:, statePrefix:, usedPrefix:)` — read
  the tour state and the counters the app's own tip engine already wrote,
  instead of copying six key families across in a migration of your own.

Before wiring any of these facets, list what the app persists today:
preference keys, run-once flags, schema versions. Anything carina would key
differently needs one of these knobs or a one-time copy, and the time to
decide which is before the release, not after the first support mail. The
entitlement key is the one to check first: a wrong sort order is an annoyance,
a withdrawn purchase is a refund request.

## Identity: `carina.yaml`, and the test that proves it

The last stage is the one with the most leverage per line. Komiro's identity
lived in eleven native files, each hand-edited, and the GTK window title still
said `epist` — two renames out of date. One `carina.yaml` and one `sync` fixed
all of it.

Komiro runs the CLI straight out of the framework checkout rather than
activating it globally, so the tool and the framework are never different
versions:

```bash
cd ../carina/packages/carina_cli
dart run bin/carina.dart --root ../../../komiro generate   # lib/carina.g.dart
dart run bin/carina.dart --root ../../../komiro sync       # native trees + pubspec
dart run bin/carina.dart --root ../../../komiro doctor     # exits 0 when they agree
```

What the first sync actually changed in komiro:

- `linux/runner/my_application.cc` — both GTK titles, still `"epist"`.
- `windows/runner/Runner.rc` — `CompanyName` and `LegalCopyright`, both still
  `com.example` from `flutter create`.
- `web/index.html` and `web/manifest.json` — both descriptions, still
  "A new Flutter project."
- `pubspec.yaml` — the icons block, reprojected from `carina.yaml`.

The second run printed `already in sync` and touched nothing: same bytes, same
modification times. That is worth verifying rather than trusting, because it is
what makes the command safe in a pre-commit hook.

**Generate before doctor.** The doctor fails on a missing or stale
`lib/carina.g.dart`, and it compares a sha256 of `carina.yaml`, not a
timestamp. Wire the generated constants into the app rather than leaving the
file unread — komiro's `appId`, `appName`, shake channel and User-Agent all
come from it now, which is four literals that can no longer drift from the
identity file.

**The delegate spelling.** The doctor greps `lib/` for the symbol that hands
Localizations carina's strings. It used to accept only
`CarinaLocalizations.delegate`, so an app spreading
`...CarinaLocalizations.localizationsDelegates` — idiomatic, and what
gen-l10n's own output invites — failed the check while being correctly wired;
`carina new`'s own output failed it. Both spellings are accepted now.

The proof that sync preserved komiro's identity rather than imposing carina's:
two tests the app already had, `test/core/config/desktop_web_rename_test.dart`
and `android_manifest_test.dart`, pass **unmodified** after the sync rewrote
the native trees. They assert `komiro` binary names, `dev.madbunnies.komiro`
ids and `Komiro` display names across Linux, Windows, Android and web. Finding
12 above is what happens when that gate is missing — carry it into your own
migration before running sync the first time.

Sync also reports what it cannot fix. Komiro's run named two `.iml` files left
over from the donor app and two GitHub workflows that still said `epist`, one
of them launching a simulator by a bundle id the app has not used in two
renames. All four were dead weight nobody had noticed.

## What the first device run caught

The unit suite was green for two stages before the app ever ran on hardware.
The first integration run, on an Android phone and an iOS simulator, found
three things it could not:

- **A lost accessibility announcement.** Komiro's old book card wrapped its
  progress strip in `Semantics(label: "75% read")`. `CarinaItemTile` takes
  that wording as `progressSemanticLabel`, because the percentage's phrasing
  belongs to the app and its ARBs — and the import rewrite passed `progress:`
  without it. The strip was drawn and never announced. Check every carina
  widget whose old counterpart carried a `Semantics` label: the parameter
  exists, but nothing fails when you omit it.
- **A test that had only ever run on a wide screen.** The page dock's
  far-thumbnail tap computes to x=384 with carina's lens maths, which is
  komiro's own maths, moved — fine on a 393dp iPhone, off-screen on a 360dp
  phone. The migration did not cause it; running the suite on a second device
  shape exposed it.
- **A harness that put its button under the iOS status bar.** It had passed on
  Android for as long as it existed.

None of the three was carina's fault, and none would have been caught by
`flutter test` alone. Budget a device run before calling a migration done.

## By the numbers

| | |
|---|---|
| Files deleted | 60 under `lib/`, 44 under `test/` |
| Files rewritten | 244 |
| `main.dart` | 291 → 19 lines |
| `book_processing_isolate.dart` | 358 → 232 lines |
| Unit suite | 3,460 cases, 10 skipped, green |
| Integration suite | 176 cases over 22 files, 1 skipped, green on an Android phone and an iOS simulator |
| Net | +3,564 / −18,350 |

The deletions are the point. A framework nobody consumes is not validated, and
a consumer that keeps its own copy of what the framework exports has not
adopted it.
