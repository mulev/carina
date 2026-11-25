# Changelog

## 0.1.0

The first version of carina as a framework. `0.0.1` on pub.dev is the old
proprietary stub and shares nothing but the name, so the numbering starts
again here rather than continuing from it.

- Relicensed from proprietary to BSD 3-Clause. `NOTICE.md` records where the
  code came from and who relicensed it.
- Added pub.dev metadata: `repository`, `issue_tracker` and `topics`, plus
  `.pubignore` and `dartdoc_options.yaml` so the published archive and the
  generated API docs carry only the package.
- Added the faceted import paths. Each `package:carina/<facet>.dart` is
  reserved and documents the phase that fills it; none exports anything yet.
- Added the `carina_cli` companion package: `carina.yaml`, `carina new`,
  `carina generate`, `carina sync` and `carina doctor`. It is published
  separately and ships no Flutter dependency; `docs/04-development/cli.md`,
  `docs/04-development/new.md` and `docs/04-development/sync.md` document it.
- Added the test rig an existing app can adopt. A `scripts:` key in
  `carina.yaml` names the facets carina owns: `validate` and the build-number
  script, and the native Kotlin and XCTest sources. `carina sync` writes them
  into an app that has none, and `carina doctor` names the ones that have
  drifted since. The suites themselves are `carina test`'s, so a generated
  app ships no runner script; `validators.conf` stays the repo's own.
  `docs/04-development/sync.md` and
  `docs/04-development/migrating-an-existing-app.md` document both halves.
- Added the `carina_shots` companion package and the `carina shots` command:
  a store-asset capture rig that photographs an app on a device in every
  locale it ships. Carina owns the scene contract, the capture loop, the
  guards and the host handshake; the shot list, the scenes, the fixtures and
  the locale set stay in the app. Apps take `carina_shots` as a
  `dev_dependency`, so nothing of it reaches a release build;
  `docs/04-development/store-assets.md` documents it.
- Moved the vendor plugins out of the core package. The Firebase-backed
  observability adapters are now `carina_firebase` and the
  `in_app_purchase`-backed `PurchaseStore` is now `carina_iap`, each a
  package an app adds by name; `package:carina/observability_firebase.dart`
  is gone and `InAppPurchaseStore` moved with it. `PurchaseStore` speaks
  carina's own types — `CarinaProduct`, `CarinaPurchase`, `CarinaProductQuery`
  and `CarinaStoreError` — so no `in_app_purchase` type crosses a seam carina
  publishes. An app that reports to Firebase or sells something adds one line
  to its pubspec and changes one import; an app that does neither links
  neither SDK. Measured on the reference app: 1.23 MiB of Firebase and Play
  Services classes and five Android permissions left its release APK.
- `carina doctor` now reports the stale scan's artifacts as warnings. It runs
  the scan `carina sync` runs, so the doctor is no longer silent about a
  leftover sync names: what sync lists under `stale,` the doctor prints as a
  warning with the same fix line, and the exit code stays 0. The doctor scans
  before sync's writers rather than after them, so it also names leftovers in
  files sync owns; those go away on the next `carina sync`.
- `carina new` now resolves dependencies before it writes the app's identity
  into the native projects, not after. `flutter pub get` is what creates
  `ios/Podfile`, and the identity pass is what maps an app's flavors into it,
  so in the old order every app generated with `--integration-tests` shipped a
  Podfile with no flavored build configurations — and `carina sync --dry-run`
  exited 1 on a tree `carina new` had just handed back.
- `carina new` now installs and links the Flutter version it pins, before it
  runs anything. It writes `.fvmrc` into the new directory, runs `fvm install`
  there, and resolves `flutter` and `dart` through the `.fvm/flutter_sdk`
  link for the rest of the run — so a generated app is built with the version
  it declares instead of whatever SDK the generating shell happened to have.
  The brick also ships `.envrc` and ignores `.fvm/`, matching every other repo
  here. A machine with no `fvm` prints one line naming the pin and generates
  the app on the ambient SDK as before.
- A Kotlin source directory holding no package now reads as "holds no
  package" rather than "holds the . package", which is what the scan said
  about every app generated before carina packaged its Android unit test.
- Added the rule those packages exist to keep, as a test rather than a
  convention. A plugin that binds a vendor or a business model ships as a
  separate package; a plugin that binds the platform stays in core and is
  listed in `test/pubspec_plugin_policy_test.dart` with the reason it is not
  a vendor choice. Six are listed: `path_provider`, `shared_preferences`,
  `url_launcher`, `connectivity_plus`, `device_info_plus` and
  `permission_handler`. Any other plugin in the pubspec fails the suite.
- `carina doctor` now reports an adapter package the app's code imports but
  has not declared, and no longer tells an app using `monetization` to add
  `in_app_purchase` — it asks for `carina_iap`. The `observability` subsystem
  asks for nothing: its interfaces have working no-op defaults, and the
  reporter behind them is the app's choice.
- Added the design system's guidance anchors, so a spotlight can point at a
  control carina builds for itself: `CarinaFab.mainFabKey`,
  `CarinaFabAction.actionKey` and `CarinaAppBar.searchButtonKey` key the
  individual control rather than the subtree around it, and
  `CarinaFab.forceExpanded` shows the action rows with no user tap. All four
  are optional; every existing call site behaves as before.
- The theme's context getters are `context.carinaColors` and
  `context.carinaShadows`, not `colors` and `shadows`. `colors` is the most
  common `BuildContext` getter an app writes for itself, and two extension
  members of the same name in scope are an ambiguous extension member access
  at every call site. The l10n layer already named its getter `carinaL10n`
  for this reason; the theme layer now matches it.
- Added `CarinaConfig.debugTriggers`, so an app that boots through
  `runCarina` wires its own debug-overlay triggers — `carinaShakeTrigger`,
  for one — into the overlay the shell hosts, instead of mounting an overlay
  inside a screen and losing it on every route that screen does not cover.
  The shell still subscribes to the native shake channel; the builder's
  streams are added to it and share the 500 ms debounce.
- `CarinaRegistration.rollback` is now optional. A subsystem with no teardown
  registers without one, and the failure path skips it instead of forcing an
  empty closure. Existing registrations are unaffected.
- `CarinaRegistration` takes `isRequired`, default `false`. A registration
  that fails is now recorded through `onError`, rolled back on its own, and
  skipped — the registrations that already came up stay up and the ones
  behind it are still applied, where before a late failure unwound every
  earlier one. `isRequired: true` keeps the old launch-stopping behaviour for
  the one subsystem an app will not run without: `runCarina` logs the id and
  never calls `runApp`. Existing registrations are unaffected; opting one in
  is the single line `isRequired: true`.
- Added two seams an app needs when it adopts carina with users already on it:
  `CollectionSortPreferences` takes `fieldKey` and `directionKey`, so the sort
  keys the app already ships keep being read and written instead of resetting
  once; `CarinaMigration` takes `alreadyRan`, so a pass the app already ran
  under its own flag is adopted into carina's ledger rather than run a second
  time. Both are optional and every existing call site behaves as before.
- Added the storage keys an adopting app already ships: `StoredEntitlement`
  takes `key`, `GuidanceLedger` takes `offeredPrefix`, `shownPrefix` and
  `retiredPrefix`, and `GuidanceProgressTracker` takes `counterPrefix`,
  `statePrefix` and `usedPrefix`. A paying customer's unlock flag and a
  user's tour history are read from the keys the app's released versions
  wrote, instead of a paying user reading back as un-entitled and every
  lesson being taught a second time. All seven are optional and every
  existing call site behaves as before.
- `carina doctor` no longer tells an app to delete the `flutter_launcher_icons`
  and `flutter_native_splash` blocks `carina sync` had just written. It now
  compares the blocks against what `carina.yaml` projects and warns only when
  they differ, with `carina sync` as the fix; a block `carina.yaml` leaves
  empty is sync's to ignore and the doctor's to pass over.
- `carina sync`'s stale scan no longer reports an app's own Flutter flavor
  schemes as leftovers. A `<flavor>.xcscheme` whose `Debug-<flavor>` build
  configuration the Xcode project still declares is the app being correct;
  a scheme named for an app this one is not is still reported.
- `carina new --integration-tests` now generates an app whose native projects
  declare the flavor its integration rig builds. The rig has always run
  `--flavor fixtures` — the fixture assets are gated on it — while nothing in
  the generated tree declared that flavor on either platform, so every such
  app failed its own integration suite on Android and its own native suite's
  Gradle task. `carina sync`'s Android and iOS writers now declare the
  `prod`/`fixtures` pair, the matching Xcode build configurations and the two
  shared schemes for any app whose `carina.yaml` names the `integration`
  facet, which is also how an existing app adopting the rig gets them. The
  generated `Makefile`, README and native runner name `prod`.
- `carina shots` now names the target app's product flavor on the `flutter
  install` that stages the fixtures and the `flutter drive` that captures.
  A flavored app has no flavorless variant to resolve, so the capture could
  not run against any app with an integration rig — including carina's own
  reference app. The flavor is read off the app's native projects: none for a
  flavorless app, `prod` for a carina app, and `--flavor` for an app whose
  flavors are named otherwise.
- `carina shots` builds the app before installing it. `flutter install`
  resolves a binary and never produces one, so a capture on a tree whose
  variant was not already built failed with "does not exist. Install
  failed" before it staged anything. The install still runs — it is what
  creates the data directory the fixtures go into.
- The driver a capture starts imports `package:carina_shots/host.dart`
  rather than the package umbrella. The driver is compiled for the plain
  Dart VM, and the umbrella re-exports the harness, which imports
  `flutter_test`: that graph crashes the Dart front end in its FFI
  transformer with a message naming neither the import nor the package.
  `carina_shots` now ships the host half as its own library and compiles it
  for the VM in its own suite.
- `carina shots` hands the driver an absolute outputs directory. Two
  processes read that path from two directories — the driver resolves it
  against the app root it runs in, carina against wherever it was invoked —
  so a capture started with a relative `--root` wrote its report one level
  deeper than carina looked, and a finished run reported that it had left
  none.
- A failed drive now reports what the app said. `carina shots` quoted only
  stderr, and `flutter drive` prints the test's own failure — the scene, the
  guard, the missing plugin — on stdout, so a red capture named the exit
  code and nothing else.
- The debug overlay's shake input no longer fails an app that never
  registered the channel. `EventChannel.receiveBroadcastStream` reports a
  refused `listen` through `FlutterError`, not through the stream, so the
  `MissingPluginException` took the first frames of every app whose
  `MainActivity` or `AppDelegate` has no shake channel — and with them every
  integration test that app runs. Carina performs the handshake itself now
  and treats a refusal as "this app has no shake input", logged once.
- **Breaking.** Thirteen seams an app implements or constructs no longer use
  anonymous records. `ObservabilityServices`, `KindProcessors`, the
  `AdmissionCheck` return (now `AdmissionVerdict`), `OwnedItemMatch`,
  `CatalogAcquisitionStatus`, `CatalogItemPageSpec`, the three
  `OpdsEntryDialect` readings (`OpdsTitleReading`, `OpdsAuthorReading` and
  `OpdsDescriptionReading`), `PageThumbnail`, `CarinaAcceleration`,
  `CarinaDebugButtonSpec` and `OpdsFeedParseRequest` are each a `final class`
  with a `const` constructor and named parameters. Each was a type carina
  could never widen and a consumer had to spell out in full; a class lets
  carina add an optional field without a consumer edit and lets a consumer
  name only the fields it cares about. `ObservabilityServices` is the case
  that shows the gain: its four fields were always documented as optional and
  are now optional parameters, so an app reporting crashes only writes
  `ObservabilityServices(crashReporter: …)` instead of passing `null` three
  times. `OpdsFeedParseRequest` is the one an app meets as a parameter: every
  caller of the exported `parseOpdsFeed` builds one. Every typedef is deleted
  rather than aliased, so a consumer updates its construction sites once and
  the compiler names all of them.
- Added the rule that keeps the fourteenth from appearing, as a test rather
  than a convention. `test/package/published_records_test.dart` fails on a
  record typedef anywhere under `lib/`, `carina_firebase/lib` or
  `carina_iap/lib` — behind a wrapper (`Future<({…})> Function(…)`) and
  positional (`(int, String)`) included — and on a record answered by a
  member of an interface, a mixin or an `abstract final class` there. A
  record carina builds and an app only reads is listed with the reason it is
  carina's to widen; seven are: `DuplicateMatch`, `ProcessingJob`,
  `ProcessedFile`, `CarinaBootResult`, `CatalogSourceCandidate`,
  `CatalogItemView` and `CatalogEntryDetail.fetch`. Reading a field by name
  does not care how many other fields exist, which is why those stay records
  and the thirteen above could not.
- Added the `carina l10n` commands and moved the locale pipeline into
  `carina_cli`. `l10n update` upserts translations into ARB files, `l10n
  review` runs the per-locale review and merges the rewrites it accepts, and
  `l10n ios` wires per-locale `.lproj` resources into an iOS project. All
  three read the ARB directory and the filename prefix from the app's
  `l10n.yaml`, so one copy serves every app instead of a fork per repo. The
  review prose and the iOS UUID seed live in a new `carina_l10n.yaml` at the
  app's root, and `carina new` writes one. The three Python scripts they
  replace — `scripts/update_locales.py`, `scripts/validate_l10n.py` and
  `scripts/add_ios_lproj.py` — are gone, along with their test file and the
  `scripts/` exclusion in `.pubignore`.
- Added `carina l10n ios-strings`, which fills in the
  `ios/Runner/<locale>.lproj/Localizable.strings` tables `carina l10n ios`
  creates empty. It takes the same `{"locale": {"key": "value"}}` payload as
  `l10n update`, upserts each locale's keys and rewrites a table only when a
  value actually moved. This replaces fablum's `scripts/update_ios_strings.py`,
  the last locale script any app still owned.
- Fixed `carina doctor` reporting six errors on every app `carina new`
  generates. Run with `--all`, it demanded `flutter_localized_locales` for
  `l10n`, `http` and `xml` twice over for `catalog` and `opds`, and
  `sensors_plus` for `debug` — packages carina already links, or in the
  sensor's case deliberately does not link. The facet→packages table behind
  those errors is gone and nothing replaces it: a facet is a seam and mandates
  no package, because the implementation behind it is the app's choice. The
  only dependency the doctor still reads off a facet is the
  `flutter_localizations` + `intl` pair the app's own gen-l10n output imports.
- Generalized the doctor's adapter-package check into a declared-import check.
  It reports any `package:` import under an app's `lib/` that the pubspec
  declares in none of its three dependency blocks, so `carina_firebase` and
  `carina_iap` are instances of the rule rather than a hardcoded pair — an
  app's own item-store or picker package is held to it too, and the app's own
  package name is never reported.
- Fixed `carina new` leaving an app that fails its own `carina doctor`. It
  wrote `carina.yaml` and never `lib/carina.g.dart`, so the doctor's first
  check — the generated config exists — failed on every freshly scaffolded
  app, and the docs listed that as a step the developer still had to take.
  `new` now writes the file itself, before the formatter runs over it, and
  both `carina new` scenarios in the suite assert the doctor is clean.
- Raised the SDK floor. `environment.sdk` is now `^3.12.0` and
  `environment.flutter` is now `>=3.44.7`, in every carina package and in the
  app template `carina new` renders. This is a breaking change for an app on
  an older Dart or Flutter: it will no longer resolve carina. The repository
  itself builds against the version `.fvmrc` names, which
  `docs/04-development/toolchain.md` explains.
- `carina sync` now writes the supported toolchain into an app it syncs: the
  `.fvmrc` pin, the `environment:` floors in `pubspec.yaml` and every
  `subosito/flutter-action` step, which it points at the version file instead
  of a literal. `carina new` generates an app already pinned, rendered from
  the same constant rather than copied into the template. An app bumps its
  Flutter version by taking a newer carina and running `carina sync`.
- The Android unit test `carina new` writes now sits in the app's own Kotlin
  package, at `android/app/src/test/kotlin/<application id>/MainActivityTest.kt`
  with the matching `package` declaration, instead of at the root of the test
  source set. A generated app no longer reports an orphan source directory the
  first time it runs `carina sync`. An app generated before this change gets
  the packaged file on its next sync; the flat leftover is reported, not
  deleted, because moving source is the developer's call.
- `CollectionView.firstCellKey` now keys the first **item** cell rather than
  the first cell, and keys nothing while the collection is editing. A guidance
  lesson about the first item keeps its anchor while an import or a failed
  download sits at the head of the grid, and loses it while the long press it
  teaches has stood down.
- Added `ItemProcessingRunner.inFlight(id)`, the run behind one in-flight id.
  A collection drawing a placeholder per running import can clear that
  placeholder when its own run ends; before this, `inFlightIds` said what was
  running and nothing said when one finished.
- Added `CarinaAppBar.searchTooltip` and `CarinaSearchField.cancelLabel`. Both
  labels fell back to `MaterialLocalizations` with no way to say them in the
  app's own words, which read identically in English and differently in
  sixteen and eight other languages. The catalog's own search field now passes
  carina's `commonCancel` rather than the platform's word, so an app that
  replaces carina's strings reaches it.
- Added `CarinaItemTile.coverPlaceholder`, drawn over the card's own surface
  when an item has no cover file or one that will not decode. A framework may
  not pick the glyph that says "nothing here"; before this an app could not
  either.
- Named `CarinaDebugActions.fireToasts` and `.localeOverride` individually.
  `builtIn` still lists both, but an app whose developer menu has a settled
  order can now place them in it instead of having carina's two decide where
  the app's own begin.
- `HelpSheet.show` now takes a `HelpContent` **builder** and an optional
  `refreshOn` listenable, and rebuilds the sheet on it. An answer that quotes
  something which moves — a quota, a count — followed a snapshot taken when
  the sheet opened.
- An expanded FAQ answer is no longer wrapped in a left alignment, so it falls
  back to `ExpansionTile`'s centred default, and FAQ search matches the query
  as typed rather than trimmed: a trailing space narrows again instead of
  being dropped.
- `CarinaStartupMigrations` now pays `settleDelay` between one pass and the
  next whether or not the first did any work. The delay is about the frames
  still being built, not only about the pass before it, so an upgrading
  install no longer starts its second pass straight into its own first frames.
- A startup registration that fails is now reported through `CarinaLogger`
  rather than `debugPrint`, so an app whose sink forwards errors to its crash
  reporter hears about a subsystem that never came up.
- **Breaking:** `HelpSheet.show`'s `contentBuilder` now takes the sheet's own
  `TextEditingController` beside the `BuildContext`, and the sheet creates and
  disposes it. A builder that needs no field takes the parameter and ignores
  it; the `content:` value shape is unchanged. An app that held a controller
  across `show`'s future was disposing it at the *start* of the dismissal
  transition, which left a composer field reading a disposed controller for
  the length of that transition — visible as `A TextEditingController was used
  after being disposed.` when the sheet was dragged to its lowest detent.
- **Breaking:** `CatalogAcquisitionController.capabilities` is now a required
  `CatalogCapabilities Function()` instead of a value defaulting to
  `CatalogCapabilities.stranger`, and the controller calls it when it makes a
  detail request. The record is learned from the root response, after the
  controller is built, so a value could only ever be the stranger — which is
  what every tapped row's detail request was spending: the wrong timeout, and
  a page read by whichever dialect parses it rather than the source's own.
  `CatalogView` answers the callback from the front page it already owns; an
  app that constructs the controller itself passes the record the same way.
- **Breaking:** `package:carina/opds.dart` no longer exports
  `GutenbergEntryDialect`, and `OpdsCatalogSource.defaultDialects` ships the
  `standard` key alone. One catalogue's habits are the app's, not the
  framework's: an app that browses Project Gutenberg writes that reading as an
  `OpdsEntryDialect` of its own and registers it through the `dialects`
  parameter, the spread `docs/02-architecture/opds-dialect.md` already shows.
  The interface, the three readings, `StandardEntryDialect`, the `dialects`
  parameter and `OpdsLanguageNames` are unchanged.
- **Breaking:** `GuidanceHost` records a lesson's offer one frame after the
  presentation mounts, and only when the box its presenter painted measures
  non-empty inside the window. `GuidancePresentation` carries a required
  `paintedKey` for that measurement: a presenter that does not attach it to
  the box it paints will never have a lesson recorded, and never have one
  banked by either exit. Both renderers carina ships attach it. A
  presentation that reaches no frame is logged on the `Guidance` channel and
  taken down with the ledger untouched, so the lesson is offered again
  instead of being spent by an attempt the user never saw.
- **Breaking:** `GuidanceInhibitor` gained `Listenable? get changes`. An
  inhibitor that can stop inhibiting says so, and the host asks again when it
  does; return `null` for one whose answer never moves. Without it a lesson
  refused while something was in the way stayed refused until the next launch,
  because nothing told guidance the way was clear. An external implementer of
  this interface must add the getter.
- **Breaking:** `CarinaPaywall.show`'s `config` is now a
  `MonetizationConfig Function(BuildContext)` instead of a value. The resolver
  runs on the sheet's own route rather than the caller's, so a caller that
  pops itself as the sheet opens no longer takes the sheet's configuration
  down with it. Pass `(_) => myConfig` where a value was passed before; an app
  that reads the config off its own context should pass that lookup as the
  callback so it resolves against the sheet.
- Fixed the debug locale-override panel, whose own list captured every drag
  inside the sheet and left the supported-locale list stuck near its top. The
  list no longer takes drags; the sheet scrolls it.
- `CatalogSearchController` now owns the `textController` its session's search
  field draws from, so clearing a search empties the field on every path that
  clears one — the trail, the return to the front page, and the action under a
  fruitless search.

## 0.0.1

- Initial placeholder release. Reserves the `carina` package name on pub.dev.
  No public API yet.
