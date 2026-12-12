# Migrating an existing app onto carina

Two apps have done this. Komiro is a manga reader that was close to its first
release; fablum is a 3.1.0 ebook and audiobook reader with 51 locales, paying
customers and three years of stored preferences on every installed device.
Komiro took one pass. Fablum took six, over a month, and found everything the
first migration could not — because most of what hurts is not in the API, it is
in what the app already persisted.

This page is the recipe. [`migration/komiro.md`](../migration/komiro.md) is the
first app's record, and the fablum slice in the framework plan is the second's.

## What it costs

| | komiro | fablum |
|---|---|---|
| Deleted under `lib/` | 60 | 179 |
| Deleted under `test/` and `integration_test/` | 44 | 271 |
| Files touched in total | 244 | 860 |
| `main.dart` | 291 → 19 lines | 132 → 52 lines |
| Net diff | +3,564 / −18,350 | +9,486 / −126,183 |
| Stages | 1 | 6 |
| Unit suite after | 3,460 cases | 3,312 cases |

Read the deletion column twice. The insertions are small because almost nothing
is written during a migration: the app hands carina a declaration and deletes
the implementation behind it. If your diff is adding as much as it removes, the
app is wrapping the framework rather than adopting it.

The hidden cost is in the two rows that are not there. Fablum's largest single
expense was a rename nothing in the plan predicted (`Book.id` became
`Book.rowId`, 80 call sites — see *The rename you are not expecting* below),
and its second largest was 110 localization keys leaving 51 ARB files. Neither
is framework work. Both are unavoidable.

## Stage it, and sequence the stages

Fablum ran six stages, each one a commit behind a green suite:

1. **Chassis** — bootstrap, theme, generic utils, the image pipeline,
   observability contracts, cross-cutting services. This is the stage that
   deletes the design system, so it touches every file in the app.
2. **Item and collection** — the model implements `CarinaItem`, the shelf hosts
   `CollectionGrid`, the sort and search controllers go.
3. **Acquisition, catalog and OPDS** — the import pipeline, the download
   manager, the catalog chrome.
4. **Features** — monetization, guidance, help, the debug overlay.
5. **Identity and localization** — `carina.yaml`, `carina sync`, and the keys
   whose strings carina now draws.
6. **Sweep** — the tests whose subject left, the duplication guard with an
   empty allowance, the device run.

The order is forced, not chosen. Each stage deletes the code the next stage's
tests still compile against, so running them out of order means a tree that
does not analyse with no checkpoint to stop at. Within a stage the opposite is
true: delete the widget and rewrite its forty call sites in **one** pass, never
two, for exactly the same reason.

A small app can collapse all six into one, as komiro did. The threshold is not
file count, it is whether a single red suite can still tell you which change
broke it.

## The rule that decides every file

A file leaves the app when both consumers had it. It stays when the behaviour
is the app's.

That sounds obvious and it is not, because the two halves are usually in the
same file. Fablum's `cover_format_migration.dart` is the clean example: the
`compute`-isolate pass that re-encodes covers stayed, the run-once flag around
it left, and the file got shorter instead of disappearing. Expect roughly a
third of your delete list to resolve this way once you actually read the file.

Three verdicts, written down before anything is touched:

- **Delete** — carina exports the behaviour. The call sites move to carina's
  name.
- **Adapt** — the app keeps the file and wires it to a named carina seam. Most
  of the interesting work is here.
- **Keep** — carina has no opinion. Fablum's audiobook tree, its genre
  classifier and its delete workflow are all in this column, and so is its
  file picker, because carina's acquisition facet takes a path and ships no
  picker at all.

Half the verdicts change once the file is read. Write them down anyway: the
list is what keeps a stage from growing while you are inside it.

Two directions people get wrong. A file with one consumer does not belong in
the framework even when it fits the interface perfectly — that is why komiro's
DiViNa processor stayed. And a file that only *looks* generic often is not:
fablum's sort menu reads like carina's `CollectionSortMenu` until you notice
the dark-mode switch, the premium row and the help row underneath the sort
section, none of which carina's menu has a slot for.

## Write the duplication guard before you delete anything

One test, in the app's own suite: collect every top-level declaration carina's
barrels export, walk the app's `lib/`, and fail on any file that re-declares
one. Apply the vocabulary rename before comparing, so a lingering
`BookSimilarity` is caught against carina's `StringSimilarity`.

It is worth the hour it takes for three reasons:

- **A negative control.** A second case plants a colliding declaration in a
  synthetic source and asserts the matcher trips. Without it a broken parser
  makes the gate pass by finding nothing, and it will stay green for months.
- **An allowance with a staleness check.** A six-stage migration cannot be
  green on day one, so the map holds the known collisions and the stage that
  clears each. The check that matters is the other direction: an entry whose
  file is already gone fails too, which is what keeps the map honest. Fablum's
  gate caught its own stale entry twice.
- **It runs in the normal suite.** Not a script someone remembers. A deleted
  subsystem creeps back in a merge; this is the thing that notices.

The allowance is empty at the end or the migration is not finished.

## Carrying state the app already ships

This is the section komiro could not have written. Carina's defaults invent
their own storage keys, which for a new app is correct and for an upgrade is a
silent reset. Every one of them is now a parameter, because fablum hit all five:

| Knob | Without it |
|---|---|
| `StoredEntitlement(key:)` | every paying customer reads back un-entitled and is asked to buy what they own |
| `GuidanceLedger(offeredPrefix:, shownPrefix:, retiredPrefix:)` | the whole onboarding tour runs again for users who finished it two years ago |
| `GuidanceProgressTracker(counterPrefix:, statePrefix:, usedPrefix:)` | the behaviour that earns a lesson counts from zero |
| `CollectionSortPreferences(fieldKey:, directionKey:)` | the shelf's sort order resets once |
| `CarinaMigration(alreadyRan:)` | one-time passes that rewrite files or rows run a second time |

Before wiring any facet, list what the app persists today: preference keys,
run-once flags, schema versions. Then check each against what carina would
write. The entitlement key is the one to do first — a reset sort order is an
annoyance, a withdrawn purchase is a refund request and a support thread.

Where the knobs run out:

**A prefix is not always enough.** Fablum's 2.x tour recorded completed
*phases*, not lessons, and no prefix can turn `onboarding_reader_completed`
into two lesson ids. That part stayed a one-time pass — about forty lines,
which is what the five knobs above reduced a 107-line migration to. Budget for
one of these; the knobs cover the shape, not the semantics.

**Carina splits state from behaviour and your app may not have.** A re-arm
clears counters written with `increment` and keeps those written with `set`, so
the two prefixes must not nest. Fablum had filed both under `tip_progress_`,
so its shelf count moved to a new key and the old one is deleted on first
launch rather than read as a counter.

## Where each seam is handed over

`CarinaConfig` carries no `kinds:`, no `entitlement:`, no `processors:`. Each
facet takes its own, and an adopter who reads the config class first will
conclude the support is missing. It is not:

| Seam | Declared app-side as | Handed to carina by |
|---|---|---|
| Item kinds | an `ItemKindRegistry` | the facet that consumes it — store, picker, scanner |
| Entitlement | a `CarinaEntitlement`, or `StoredEntitlement` with your key | `Monetization.fromConfig` |
| Import processors | `ItemProcessor` functions | the import pipeline the app builds |
| Catalog dialect and acquisition | a `CatalogBrowseSpec` | `CatalogPage` |
| Debug actions and triggers | `CarinaConfig.debugActions` / `debugTriggers` | the shell, at boot |
| Slots, locales, services, migrations, lifecycle | `CarinaConfig` | `runCarina` |

### Two seams arrive as packages, not as imports

Carina's core links no vendor plugin, so two of its implementations live
outside it. An app that reports to Firebase adds `carina_firebase` to its
pubspec and imports `package:carina_firebase/carina_firebase.dart`; an app
that sells something adds `carina_iap` and imports
`package:carina_iap/carina_iap.dart`. Everything else about those facets —
the four observability contracts, the paywall, the entitlement, the purchase
state machine — stays in `carina` and needs nothing extra.

Neither is on pub.dev yet, and both resolve `carina: ^0.1.0`, so until carina
publishes an app takes the adapter by path and overrides `carina` to the same
checkout — a package resolves from one source only. The shape, and the
release order that ends it, are in
[dependencies.md § Releasing the sibling packages](dependencies.md#releasing-the-sibling-packages).

Declare them even if the app's graph already happens to carry them. A
transitive dependency is not a contract, and the day the graph changes the
import stops resolving; `carina doctor` reports exactly this case.

## The rename you are not expecting

`CarinaItem.id` is a `String`. Fablum's `books.id` is an
`INTEGER PRIMARY KEY AUTOINCREMENT` that eight tables and every service
signature pass as an `int`. One name cannot be both, so the column's accessor
became `Book.rowId` and the contract's `id` derives from it — 80 call sites
across `lib/`, `test/` and `integration_test/`, and the single largest cost of
that stage.

The part worth knowing in advance: **the analyzer finds the rename, but not all
of it.** Thirty-one cases went red *after* `flutter analyze` was clean, because
`book.id == bookId` and `expect(book.id, 1)` are legal `String`/`int`
comparisons that are simply always false. Two of those were production defects
the suite caught and the compiler could not. Turn on
`unrelated_type_equality_checks`, then run the whole suite anyway.

## Identity last

`carina.yaml`, then `generate`, then `sync`, then `doctor`. Last, because
anything earlier gets re-run after every rename, and because it is the cheapest
leverage in the migration: one manifest replaces identity scattered across
eleven native files.

```bash
cd ../carina/packages/carina_cli
dart run bin/carina.dart --root ../../../yourapp generate   # lib/carina.g.dart
dart run bin/carina.dart --root ../../../yourapp sync       # native trees + pubspec
dart run bin/carina.dart --root ../../../yourapp doctor     # exits 0 when they agree
```

Both migrations found the same thing on the first sync: values nobody had
revisited since `flutter create` or an old rename. Komiro's GTK window title
and fablum's both still said `epist`, two renames out of date. The macOS and
Windows copyright fields still said `com.example`. The web manifest still
described "A new Flutter project."

Verify these rather than trusting them:

- **Write the identity test before the first sync**, not after. It reads
  `carina.yaml` and asserts every identifier on disk against it — pubspec, both
  Apple projects, Android, Windows, Linux, web. Komiro's equivalent predates
  carina and is what caught the sync writing a tagline into a Windows field
  that holds a name. An app without that gate finds out from a store review.
- **Verify idempotency with `stat`.** A second sync should print
  `already in sync` and leave the same bytes *and* the same modification times.
  That is what makes the command safe in a pre-commit hook, and it is one
  command to check.
- **Read the generated constants.** App id, display name, user agent, support
  address, shake channel: wire them in and delete the literals. Fablum removed
  four that could drift from the manifest and gained one place to change them.

Sync also reports what it cannot fix. Fablum's run found a GitHub workflow
still tagging coverage with the donor's name.

## Run it on a device before calling it done

Budget for this. Fablum's unit suite was green for five stages — 3,312 cases
— before the app ran on hardware once, and the first integration run came
back 60 failures out of 196. Four rounds later it was green. Not one of the
five defects behind those failures was visible to `flutter test`:

- **A singleton captured at construction.** The app-wide import pipeline is a
  `static final`; it took the mutation notifier in its constructor, and a test
  that swapped that notifier left the pipeline notifying a disposed object.
  Every import after that point threw inside the store callback. Resolve
  swappable singletons at use, not at construction.
- **A startup step only the real launch performs.** The shelf renders an
  app-wide download manager installed from `onReady`. Carina holds the splash
  until `onReady` finishes, so production is safe — but three suites mount the
  home screen directly and had never needed that wiring before.
- **A rename the analyzer half-finds.** See above: `String` against `int` in
  eleven more assertions, all in files the unit suite does not compile.
- **Strings and keys that moved.** The paywall's title, the duplicate sheet's
  title, the image cache's directory name, the guidance prefixes. A test that
  hardcodes a donor string passes until the widget drawing it is carina's.
- **A schema number that collided.** Fablum's pre-carina capability document
  also called itself `schema: 1`, so carina's decoder accepted it and filled
  every field with a default. An upgrading install kept a catalog with no
  language codes and no search template, and the "replace what we cannot
  read" repair never fired because the document *was* readable.

Komiro's first device run found three more, none of them carina's fault: a
lost accessibility label on a progress strip, a tap coordinate that had only
ever been computed on a wide screen, and a harness button under the iOS status
bar.

Check every carina widget whose predecessor carried a `Semantics` label. The
parameter exists on the carina side, nothing fails when you omit it, and the
import rewrite will omit it.

If the app ships a deterministic screenshot rig, capture the set before the
first stage and again after the last, on the same devices with the same seed,
and diff the trees shot by shot. Every difference is either explained or fixed.
That is a parity proof the behaviour suite cannot give you.

## What these two migrations fixed in carina

Everything below was found by an app, not by the framework's own tests. None of
it was worked around by keeping an app-side copy.

| Bead | What was wrong | What exists now |
|---|---|---|
| `carina-ocr` | the FAB and app bar subtrees are built inside carina, so an app spotlighting them could not reach the widgets | `mainFabKey`, `actionKey`, `searchButtonKey`, `forceExpanded` |
| `carina-1ho` | the shell fed its overlay exactly one debug trigger, and `CarinaRegistration.rollback` was required | `debugTriggers`, and rollback is optional |
| `carina-uih` | `carina sync` wrote the app's tagline into Windows `FileDescription`, which holds its name | `FileDescription` comes from `display_name` |
| `carina-53o` | `CarinaLogger` forwards nothing by default, so an app that adopted observability silently lost its breadcrumbs | `CrashReporterLogSink`, and the gap is documented |
| `carina-nwm` | sort preferences and startup migrations could not read a shipping app's keys | `CollectionSortPreferences(fieldKey:, directionKey:)`, `CarinaMigration(alreadyRan:)` |
| `carina-0d2` | the entitlement flag and the whole guidance ledger were hardcoded keys | `StoredEntitlement(key:)`, `GuidanceLedger(...)`, `GuidanceProgressTracker(...)` |
| `carina-t31` | `carina doctor` warns about the pubspec blocks `carina sync` just wrote, and the stale scan reports Flutter's own flavor schemes as donor leftovers | in progress |
| `carina-6ds` | the runner scripts were rendered by `carina new` and only by `carina new`, so an existing app had no supported path to adopt them | `scripts:` in `carina.yaml`, written by `carina sync` and reported by `carina doctor` |

One gap is still open:

- `carina-0b9` — the locale pipeline hardcodes carina's own ARB directory and
  filename pattern, so it cannot be pointed at a consumer. Both apps kept their
  own locale scripts.

The scripts were the other one, and they are not a gap any more — carina runs
the suites itself. Declare what your app's tests need:

```yaml
scripts: [runners, native]

tests:
  flavor: fixtures
  gradle_unit_task: ":app:testProdDebugUnitTest"
  exclude_tags: [capture]
```

Point `validators.conf` at carina — it stays your file, so you write these
rows yourself:

```
phase-exit | suites | carina test all --skip-integration --no-rerun
finalize   | all    | carina test all --parallel
```

Then delete your own runners, in the same commit:

```sh
git rm scripts/run_all_tests.sh scripts/run_native_unit_tests.sh \
       scripts/run_integration_tests.sh scripts/selftest_*.sh
carina sync      # writes ./validate, the build-number script and the native test sources
carina doctor    # names every one that has drifted since — fix: carina sync
```

`validators.conf` stays yours. Carina writes the runner your rows call, never
the rows that decide when they run. A second `carina sync` on a synced tree
writes nothing, and a facet you do not declare is a file carina never touches:
an app that keeps its own scaffolding omits the key.

## Checklist

- [ ] Inventory every file under `lib/` against carina's barrels: delete,
      adapt, or keep. Write it down.
- [ ] List every preference key, run-once flag and schema version the app
      persists, and check each against what carina would write.
- [ ] Duplication guard in the suite, with a negative control and a stale-entry
      check.
- [ ] Identity test asserting the native trees against `carina.yaml`, written
      before the first sync.
- [ ] Stages sequenced; one pass per stage, never two.
- [ ] `carina_firebase` and `carina_iap` declared by the apps that need them,
      and `carina doctor` green on the result.
- [ ] `Semantics` labels re-checked on every adopted widget.
- [ ] Device run on at least two screen sizes.
- [ ] Duplication allowance empty, and no shim, alias or re-export left behind.
