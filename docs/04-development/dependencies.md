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
| `logger` | `^2.6.2` | 2.8.0 | MIT | `CarinaLogger`'s console output, through `package:logger/web.dart`: the umbrella library's file outputs import `dart:io` and would keep carina off WASM |
| `image` | `^4.5.4` | 4.12.0 | MIT | JPEG re-encode and downscale in `images` |
| `crypto` | `^3.0.3` | 3.0.7 | BSD-3-Clause | sha1 file names in `RemoteImageCache` |
| `http` | `^1.6.0` | 1.6.0 | BSD-3-Clause | `HttpService`'s transport, `RemoteImageCache`'s injected client |
| `path_provider` | `^2.1.1` | 2.1.6 | BSD-3-Clause | the OS cache directory `RemoteImageCache` defaults to |
| `path` | `^1.8.3` | 1.9.1 | BSD-3-Clause | path joins in the image store and remote cache |
| `connectivity_plus` | `>=6.0.0 <8.0.0` | 7.3.2 | BSD-3-Clause | which interfaces the device has, in `ConnectivityService` |
| `internet_connection_checker_plus` | `>=2.0.0 <4.0.0` | 3.1.3 | BSD-3-Clause | the reachability probe `ConnectivityService` corroborates with |
| `url_launcher` | `^6.3.0` | 6.3.2 | BSD-3-Clause | `launchExternalWebUrl` |
| `shared_preferences` | `^2.2.2` | 2.5.5 | BSD-3-Clause | `ThemePreferenceService` |
| `sqflite_common` | `^2.5.6` | 2.5.6 | BSD-2-Clause | `SqfliteItemStore`'s `Database`, `DatabaseFactory` and `DatabaseExecutor` |
| `permission_handler` | `>=11.3.1 <13.0.0` | 12.0.3 | MIT | the OS prompt `requestStoragePermission` raises in `acquisition` |
| `device_info_plus` | `>=10.1.2 <14.0.0` | 13.3.0 | BSD-3-Clause | the Android SDK level that picks which storage permission to ask for |
| `xml` | `>=6.3.0 <8.0.0` | 7.0.1 | MIT | the Atom documents `OpdsFeedParser` reads, in `opds.dart` only |

The ranges span two or more majors on purpose. Apps on carina already pin
these plugins at older majors (fablum and komiro hold `xml: ^6.3.0` and
`connectivity_plus: ^6.0.0`), and a caret on the newest major would stop them
resolving carina at all. Carina uses a narrow slice of each, which every major
in the range keeps: `OpdsFeedParser` matches `<language>` by local name
because the wildcard argument to `findElements` was renamed between xml 6
and 7. `flutter pub downgrade` followed by `flutter analyze` checks the floor.

`permission_handler` stops one major short of the newest. Version 13 brings
`permission_handler_android` 14, whose AAR metadata requires compileSdk 37,
and an app on Flutter 3.44's default of 36 fails `checkDebugAarMetadata` —
every app `carina new` generates did. pana deducts 10 points for the cap
until Flutter's default moves.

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
from `carina.dart` named it — but it is a *plugin*, and a plugin registers
natively in every app that depends on the package declaring it. The
mechanism, once, is
[overview.md § The plugin problem](../02-architecture/overview.md#the-plugin-problem);
`carina_iap` is what it buys here.

## Which plugins carina may take

A plugin is not an ordinary dependency: Flutter builds
`GeneratedPluginRegistrant` from the dependency graph rather than from the
import graph, so tree-shaking never reaches it. See
[overview.md § The plugin problem](../02-architecture/overview.md#the-plugin-problem)
for why that is, and what it cost.

The rule:

> A plugin that binds a **vendor** or a **business model** ships as a separate
> package. A plugin that binds the **platform** stays in core.

Six plugins bind the platform and stay. Each row is an entry in
`platformPlugins` in `test/pubspec_plugin_policy_test.dart`, with its reason,
and the suite fails on any direct dependency that is a plugin and is not
listed — it reads each dependency's own pubspec for a `flutter: plugin:`
block, so a federated plugin that ships no platform directory is caught too.
The list is pinned the other way as well: an entry that is no longer a
dependency fails the same suite.

| Plugin | Why it stays | What it merges into a consumer |
|---|---|---|
| `path_provider` | one right way to find the OS cache and documents dirs | nothing |
| `shared_preferences` | one right way to keep a handful of small settings | nothing |
| `url_launcher` | one right way to hand a URL to the platform browser | one `WebViewActivity` component |
| `connectivity_plus` | one right way to ask which interfaces are up | one `ACCESS_NETWORK_STATE` permission |
| `device_info_plus` | the Android SDK level decides which permission to ask for | nothing |
| `permission_handler` | one right way to raise the OS permission prompt | nothing |

Six left, and they were the ones with real cost: the five `firebase_*`
plugins into [`carina_firebase`](#firebase-adapters), `in_app_purchase` into
[`carina_iap`](#store-adapter). Adding a plugin to the core means adding a row
above with a reason that survives the question *could a reasonable app want a
different answer?* — and if it could, the plugin belongs in a package of its
own instead.

### What the split measured

The reference app in `example/` built as a release APK for `android-arm64`,
once at the commit before the split and once after:

| | before | after | change |
|---|---:|---:|---:|
| APK | 24,061,566 B | 23,409,691 B | −651,875 B (−2.7%) |
| `classes.dex`, uncompressed | 2,787,592 B | 1,496,748 B | −1,290,844 B (−46%) |
| `lib/arm64-v8a/libapp.so` | 7,209,904 B | 7,275,440 B | +65,536 B (+0.9%) |

The dex column is where Firebase lived: 1.23 MiB of Java and Kotlin, mostly
Play Services, left the binary. The APK figure is smaller because dex
compresses well. `libapp.so` grew by 65,536 B, which is four 16 KiB pages —
one padding step of an arm64 load segment, and the smallest growth these two
measurements can resolve. The seam is what that step pays for:
`PurchaseStore` speaks carina's own types now, so `carina_iap` carries a
mapping layer the old direct `in_app_purchase` calls did not need. Its real
size is bounded by that figure rather than equal to it.

Five permissions left the merged Android manifest with Firebase:
`ACCESS_ADSERVICES_AD_ID`, `ACCESS_ADSERVICES_ATTRIBUTION`, `WAKE_LOCK`,
`com.google.android.gms.permission.AD_ID` and
`com.google.android.finsky.permission.BIND_GET_INSTALL_REFERRER_SERVICE`. What
remains is `INTERNET`, `ACCESS_NETWORK_STATE`, `BIND_JOB_SERVICE`, `DUMP` and
`com.android.vending.BILLING` — the last because the example app sells a
lifetime unlock and adds `carina_iap` on purpose. An app that sells nothing
has no billing permission and no billing SDK.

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

`carina_firebase/` is the fourth publishable package in this repo, and is not
on pub.dev yet — see [Releasing the sibling packages](#releasing-the-sibling-packages)
for how to depend on it today. An app that reports to Firebase adds it by
name; an app that does not links none of these.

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

**Why these five are not in `carina`.** A plugin registers natively in every
app that depends on the package declaring it, so an import boundary —
nothing reachable from `observability.dart` naming a `firebase_*` package —
did nothing about the five native plugins, their Play Services AARs, their
CocoaPods or the `google-services.json` Firebase requires at init. A package
boundary does. See
[overview.md § The plugin problem](../02-architecture/overview.md#the-plugin-problem)
and [observability.md](../02-architecture/observability.md).

## Store adapter

`carina_iap/` is the fifth publishable package in this repo, and is not on
pub.dev yet either. An app that sells something adds it by name; an app that
does not links neither Play Billing nor StoreKit.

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

## Releasing the sibling packages

Neither adapter is on pub.dev. Both resolve `carina: ^0.1.0`, and the `carina`
on pub.dev today is `0.0.1`, the placeholder that reserved the name, so
**`carina 0.1.0` has to be published first**. Until it is, nothing that
depends on either adapter resolves for anyone outside this repo. Each
adapter's own `dependency_overrides: carina: path: ..` is what makes it build
here, and an override in a dependency is ignored by the app that depends on
it.

Until carina publishes, an app takes both by path and overrides `carina` to
the same checkout, because a package resolves from one source only:

```yaml
dependencies:
  carina:
    path: ../carina
  carina_iap:
    path: ../carina/carina_iap

dependency_overrides:
  carina:
    path: ../carina
```

komiro and fablum do exactly this, and `carina new --monetization
--carina-path <checkout>` generates it. `example/` depends on the hosted
versions and puts the same paths in a `pubspec_overrides.yaml`, which
`.pubignore` keeps out of carina's archive, so the example in a pub cache
resolves from pub.dev.

The release itself runs from a whole-repo export, never from the checkout and
never from a per-package export:

```sh
git archive HEAD | tar -x -C "$(mktemp -d)"   # the export
cd <export>/carina_firebase && dart pub publish
```

Both shorter routes fail, and the error does not say why:

- `dart pub publish` inside this checkout reports *"The pubspec is hidden,
  probably by .gitignore or pubignore"* and a missing LICENSE. The root
  `.pubignore` excludes `carina_firebase/` to keep it out of carina's own
  archive, and pub applies that file to a subdirectory package root too.
- `git archive HEAD:carina_firebase` fails version solving: the package's
  `dependency_overrides` points at `..`, which an export of the package
  directory alone does not contain.

`test/package/publishable_test.dart` runs the working route as a dry run for
all five publishable packages, so a change that breaks it fails a suite rather
than a release.

Release order: `carina`, then `carina_cli` and `carina_shots` and the two
adapters in any order, each with its `dependency_overrides` block deleted once
the constraint it works around resolves from pub.dev.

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
