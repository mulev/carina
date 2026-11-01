# Dependencies

Carina is a framework, so every package it takes is a package its consumers
take too. Two rules follow from that.

**No copyleft, ever.** Dart links statically, so one LGPL or GPL node anywhere
in the graph propagates to every app that ships carina. A contract in carina
plus an adapter in the app is always the answer instead —
`carina_firebase` is the worked example, and
`test/package/no_flureadium_import_test.dart` fails the build if the rule is
broken.

**Read the licence, don't assume it.** Each row below was checked in the
resolved package's own `LICENSE` under `~/.pub-cache/hosted/pub.dev/`, not from
pub.dev's badge:

```sh
grep -l "Neither the name" ~/.pub-cache/hosted/pub.dev/<pkg>-<version>/LICENSE
```

A new dependency is added with its licence in the same change — in
`pubspec.yaml` as a comment, and here as a row.

## Runtime

| Package | Constraint | Resolved | Licence | Used by |
|---|---|---|---|---|
| `flutter` | SDK | — | BSD-3-Clause | everything |
| `flutter_localizations` | SDK | — | BSD-3-Clause | `utils` — locale resolution and the fallback delegates; `l10n` — the three `Global*` delegates |
| `intl` | `any` | 0.20.2 | BSD-3-Clause | ICU message formatting under the generated `CarinaLocalizations` |
| `flutter_localized_locales` | `^2.0.5` | 2.0.5 | MIT | `localizedLanguageName` in the `l10n` facet |
| `logger` | `^2.6.2` | 2.8.0 | MIT | `CarinaLogger`'s console output |
| `image` | `^4.5.4` | 4.12.0 | MIT | JPEG re-encode and downscale in `images` |
| `crypto` | `^3.0.3` | 3.0.7 | BSD-3-Clause | sha1 file names in `RemoteImageCache` |
| `http` | `^1.6.0` | 1.6.0 | BSD-3-Clause | `HttpService`'s transport, `RemoteImageCache`'s injected client |
| `path_provider` | `^2.1.1` | 2.1.6 | BSD-3-Clause | the OS cache directory `RemoteImageCache` defaults to |
| `path` | `^1.8.3` | 1.9.1 | BSD-3-Clause | path joins in the image store and remote cache |
| `connectivity_plus` | `^6.0.0` | 6.1.5 | BSD-3-Clause | which interfaces the device has, in `ConnectivityService` |
| `internet_connection_checker_plus` | `^2.0.0` | 2.7.2 | BSD-3-Clause | the reachability probe `ConnectivityService` corroborates with |
| `url_launcher` | `^6.3.0` | 6.3.2 | BSD-3-Clause | `launchExternalWebUrl` |
| `shared_preferences` | `^2.2.2` | 2.5.5 | BSD-3-Clause | `ThemePreferenceService` |
| `sqflite_common` | `^2.5.6` | 2.5.6 | BSD-2-Clause | `SqfliteItemStore`'s `Database`, `DatabaseFactory` and `DatabaseExecutor` |
| `permission_handler` | `^11.3.1` | 11.4.0 | MIT | the OS prompt `requestStoragePermission` raises in `acquisition` |
| `device_info_plus` | `^10.1.2` | 10.1.2 | BSD-3-Clause | the Android SDK level that picks which storage permission to ask for |
| `xml` | `^6.3.0` | 6.6.1 | MIT | the Atom documents `OpdsFeedParser` reads, in `opds.dart` only |

The Firebase adapters that use those packages live in `carina_firebase/`, and
the store adapter in `carina_iap/`, each its own published package, listed
under [Firebase adapters](#firebase-adapters) and
[Store adapter](#store-adapter) below. Nothing in `carina` names a Firebase
package or `in_app_purchase` any more.

`xml` is the `opds` facet's only dependency, and that facet is opt-in the same
way: nothing reachable from `carina.dart` names it. It still resolves into
every consumer's graph — carina is one package — but no code in it is
referenced unless the app imports `package:carina/opds.dart`, so the tree
shaker drops the parser from an app that browses something else.

`in_app_purchase` left this table for the same reason the Firebase packages
did. On the Dart side it was opt-in exactly like `xml` — nothing reachable
from `carina.dart` named it — but it is a *plugin*, so its platform code (the
Play Billing and StoreKit implementations, plus the three federated packages
they bring) was linked into every consumer's binary whether or not that app
ever built a `Monetization`. An import boundary cannot reach that; a package
boundary does, and `carina_iap` is it.

## Development

| Package | Constraint | Resolved | Licence | Used by |
|---|---|---|---|---|
| `flutter_test` | SDK | — | BSD-3-Clause | every suite |
| `flutter_lints` | `^6.0.0` | 6.0.0 | BSD-3-Clause | the base of `analysis_options.yaml` |
| `path_provider_platform_interface` | `^2.1.0` | 2.1.3 | BSD-3-Clause | `test/helpers/fake_path_provider.dart` |
| `mockito` | `^5.6.1` | 5.6.4 | Apache-2.0 | generated mocks for types carina does not own |
| `build_runner` | `>=2.10.4 <2.11.0` | 2.10.5 | BSD-3-Clause | generating those mocks |
| `fake_async` | `^1.3.1` | 1.3.3 | Apache-2.0 | the virtual clock in `http_service_abort_test.dart` |
| `sqflite_common_ffi` | `^2.4.0` | 2.4.0+2 | BSD-2-Clause | the FFI factory every `test/items/` store suite opens through |

Apache-2.0 is permissive and carries a patent grant; it is not copyleft, and
both packages here are test-only anyway.

## Command line

`carina_cli/` is a separate published package with its own pubspec, so these
never reach an app that depends on `carina`. They are listed here because the
licence rule is the repo's, not the package's.

| Package | Constraint | Resolved | Licence | Used by |
|---|---|---|---|---|
| `args` | `^2.7.0` | 2.7.0 | BSD-3-Clause | `CarinaCommandRunner` and its three subcommands |
| `crypto` | `^3.0.7` | 3.0.8 | BSD-3-Clause | the sha256 digest the generated config carries |
| `path` | `^1.9.1` | 1.9.1 | BSD-3-Clause | the path joins in `TargetApp` |
| `yaml` | `^3.1.3` | 3.1.4 | MIT | reading `carina.yaml` and the app's `pubspec.yaml` |
| `yaml_edit` | `^2.2.2` | 2.2.4 | BSD-3-Clause | the surgical `pubspec.yaml` edits `carina sync` makes — CLI-only |
| `mason` | `^0.1.3` | 0.1.3 | MIT | the `carina_app` brick `carina new` renders — CLI-only |
| `test` | `^1.31.1` | 1.31.1 | BSD-3-Clause | the CLI suites — CLI-only, dev |
| `lints` | `^6.1.0` | 6.1.0 | BSD-3-Clause | the base of `carina_cli/analysis_options.yaml` — CLI-only, dev |

`carina_cli` depends on neither Flutter nor `carina`: an edge to a package
whose pubspec says `flutter: sdk: flutter` would make `dart pub get` inside it
require the Flutter SDK, which is the guarantee the separate package exists to
keep. See [cli.md](cli.md).

`mason` is the only entry here with a graph of its own: `mason_logger`,
`archive` and `posix` are MIT; `mustache_template`, `checked_yaml`,
`json_annotation`, `win32` and `ffi_leak_tracker` are BSD-3-Clause. Each was
read from that package's own `LICENSE`; none is copyleft, and none is pulled
into an app — the brick is rendered at generation time and nothing in it ships
with the framework.

## Store-asset capture

`carina_shots/` is the third published package in this repo. An app takes it
as a `dev_dependency`, so none of this reaches a release build — which is the
whole reason the harness is not inside `carina`.

| Package | Constraint | Resolved | Licence | Used by |
|---|---|---|---|---|
| `flutter` | SDK | — | BSD-3-Clause | the widgets the capture loop drives |
| `flutter_test` | SDK | — | BSD-3-Clause | `WidgetTester` is in this package's public API — shots-only |
| `path_provider` | `^2.1.0` | 2.1.6 | BSD-3-Clause | the documents directory the fixtures are staged into |
| `flutter_lints` | `^6.0.0` | 6.0.0 | BSD-3-Clause | the base of `carina_shots/analysis_options.yaml` — shots-only, dev |
| `path_provider_platform_interface` | `^2.1.0` | 2.1.3 | BSD-3-Clause | the fake documents directory in `test/helpers/` — shots-only, dev |

`carina_shots` depends on neither `carina` nor `carina_cli`. It knows nothing
about items, collections or services: everything app-shaped arrives as a
parameter of `runShotCapture`, so there is no edge to add. The host half it
talks to — `flutter_driver` and `integration_test` — is the app's
`dev_dependency`, passed in as two functions rather than imported here. See
[store-assets.md](store-assets.md).

## Firebase adapters

`carina_firebase/` is the fourth published package in this repo. An app that
reports to Firebase adds it by name; an app that does not links none of these.

| Package | Constraint | Resolved | Licence | Used by |
|---|---|---|---|---|
| `flutter` | SDK | — | BSD-3-Clause | the `FlutterErrorDetails` the crash reporter forwards |
| `carina` | path | — | BSD-3-Clause | the four interfaces and the guarded bootstrap |
| `firebase_core` | `^3.12.1` | 3.15.2 | BSD-3-Clause | `Firebase.initializeApp` in `registerFirebaseObservability` |
| `firebase_crashlytics` | `^4.3.2` | 4.3.10 | BSD-3-Clause | `FirebaseCrashReporter` |
| `firebase_performance` | `^0.10.0+12` | 0.10.1+10 | BSD-3-Clause | `FirebasePerformanceMonitor` |
| `firebase_analytics` | `^11.4.2` | 11.6.0 | BSD-3-Clause | `FirebaseAnalyticsService` |
| `firebase_remote_config` | `^5.3.2` | 5.5.0 | BSD-3-Clause | `FirebaseRemoteConfigService` |
| `flutter_lints` | `^6.0.0` | 6.0.0 | BSD-3-Clause | the base of `carina_firebase/analysis_options.yaml` — firebase-only, dev |
| `mockito` | `^5.6.1` | 5.6.4 | Apache-2.0 | the generated mocks for the four SDK types — firebase-only, dev |
| `build_runner` | `>=2.10.4 <2.11.0` | 2.10.5 | BSD-3-Clause | generating those mocks — firebase-only, dev |
| `firebase_analytics_platform_interface` | `^4.4.3` | 4.4.3 | BSD-3-Clause | imported directly by the generated analytics mocks — firebase-only, dev |
| `firebase_performance_platform_interface` | `^0.1.5+10` | 0.1.5+10 | BSD-3-Clause | the same, for performance — firebase-only, dev |
| `firebase_remote_config_platform_interface` | `^2.0.0` | 2.0.0 | BSD-3-Clause | the same, for remote config — firebase-only, dev |

**Why these five are not in `carina`.** A plugin in a package's pubspec is
registered through `GeneratedPluginRegistrant` in every app that depends on
it, whatever that app imports. An import boundary — nothing reachable from
`observability.dart` naming a `firebase_*` package — kept the Dart adapters
out of an app that never used them, and did nothing about the five native
plugins, their Play Services AARs, their CocoaPods or the
`google-services.json` Firebase requires at init. A package boundary does.
See [observability.md](../02-architecture/observability.md).

## Store adapter

`carina_iap/` is the fifth published package in this repo. An app that sells
something adds it by name; an app that does not links neither Play Billing nor
StoreKit.

| Package | Constraint | Resolved | Licence | Used by |
|---|---|---|---|---|
| `flutter` | SDK | — | BSD-3-Clause | the SDK edge `in_app_purchase` is a plugin on |
| `carina` | path | — | BSD-3-Clause | the `PurchaseStore` seam and the carina types the adapter maps onto |
| `in_app_purchase` | `^3.3.0` | 3.3.1 | BSD-3-Clause | the store calls behind `PurchaseStore` — the whole of this package |
| `flutter_lints` | `^6.0.0` | 6.0.0 | BSD-3-Clause | the base of `carina_iap/analysis_options.yaml` — iap-only, dev |
| `in_app_purchase_platform_interface` | `^1.4.0` | 1.4.1 | BSD-3-Clause | the fake store platform the adapter suite drives — iap-only, dev |

`in_app_purchase` is a federated plugin: `in_app_purchase_android` (0.5.0)
brings the Play Billing library and `in_app_purchase_storekit` (0.4.13) brings
StoreKit, both BSD-3-Clause and both arriving transitively. That native half
is the reason this package exists — see
[monetization.md](../02-architecture/monetization.md).

## Constraints worth knowing

**`http: ^1.6.0` is a floor, not a preference.** `http.AbortableRequest` and
`http.RequestAbortedException` — what `HttpService`'s deadline is built on —
do not exist in earlier majors.

**`intl: any` is deliberate.** The Flutter SDK already pins `intl` through
`flutter_localizations`, and generated `gen-l10n` output imports it. Naming a
caret range here would give a consuming app two constraints to satisfy on a
package it never chose, for no gain.

**`build_runner` is pinned below 2.11.** From 2.11 its build script is
AOT-compiled, and `dart compile` refuses any package graph carrying a build
hook; `path_provider_foundation` ships one through `objective_c`. Lift the
ceiling once `dart compile` handles hooks, or once that hook goes away.

**Mocks are generated per test file.** Carina keeps no shared `test/mocks/`
tree: the `@GenerateMocks` spec lives above the `main()` that needs it, and
`test/helpers/mock_convention_test.dart` enforces that. See
[test-harness.md](../05-testing/test-harness.md).
