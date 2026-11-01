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
- Added `CarinaConfig.debugTriggers`, so an app that boots through
  `runCarina` wires its own debug-overlay triggers — `carinaShakeTrigger`,
  for one — into the overlay the shell hosts, instead of mounting an overlay
  inside a screen and losing it on every route that screen does not cover.
  The shell still subscribes to the native shake channel; the builder's
  streams are added to it and share the 500 ms debounce.
- `CarinaRegistration.rollback` is now optional. A subsystem with no teardown
  registers without one, and the undo pass skips it instead of forcing an
  empty closure. Existing registrations are unaffected.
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
- **Breaking.** `OwnedItemMatch` is a final class with a `const` constructor
  and named parameters, where it was an anonymous record. An
  `OwnedItemLookup` now answers with `OwnedItemMatch(item: …, score: …)`
  instead of a `(item: …, score: …)` literal, so carina can add a field to
  the match without breaking every app's lookup at compile time.

## 0.0.1

- Initial placeholder release. Reserves the `carina` package name on pub.dev.
  No public API yet.
