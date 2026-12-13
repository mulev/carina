# The carina command line

`carina_cli` is the tooling an app built on carina runs beside it: one command
scaffolds the app, one file declares its identity, one command turns that into
Dart, one command writes it into the native projects, one command reports
where the project disagrees with it, and one photographs it for a store
listing.

```sh
dart pub global activate carina_cli
carina new my_app
cd my_app
carina doctor
carina shots --locales en,de
```

`new` already ran `generate` and `sync` on the tree it wrote, so the doctor
finds nothing there. You run them again when you edit `carina.yaml`.

It is a **separate package**, at `packages/carina_cli/` in this repo. Carina itself
declares `flutter: sdk: flutter`, so a `bin/` inside it would make
`dart pub global activate carina` resolve the whole Flutter SDK to install a
command-line tool that never renders a widget. `carina_cli` depends on neither
Flutter nor `carina` — the one thing the two packages must agree on, the shape
of the generated config, is held by a fixture instead of a dependency (see
[The generated config](#the-generated-config)).

Every command takes `--root`, the app directory to operate on; it defaults to
the current directory.

## `carina.yaml`

One file at the app's root. It holds what belongs to the app and nothing that
belongs to carina: carina ships no app identity, no product id and no business
rule, so this file is where an app declares its own.

```yaml
app:
  name: fablum
  description: "Fablum - Epub, PDF & Audiobook Reader"
  version: 3.1.0
  display_name: Fablum
  display_names: {}
  bundle_id: dev.madbunnies.fablum
  application_id: dev.madbunnies.fablum
  channel_prefix: dev.madbunnies.fablum
  user_agent: "Fablum/3.1.0 (+https://madbunnies.dev/apps/fablum/; support@madbunnies.dev)"
  support_email: support@madbunnies.dev
  homepage: https://madbunnies.dev/apps/fablum/
  organization: Mad Bunnies
  previous_names: [epist]

platforms: [ios, android, macos, windows, linux, web]

scripts: [runners, native]

tests:
  flavor: fixtures
  gradle_unit_task: ":app:testProdDebugUnitTest"
  integration_entrypoint: integration_test/all_tests.dart
  device_only: []
  exclude_tags: [capture]
  noise: '^(🐛|💡|⚠|\[\[|onPageChanged:)'

shots:
  profiles:
    iphone: {platform: ios, match: iPhone}
    ipad: {platform: ios, match: iPad}
    android: {platform: android, match: android}
  seed_entrypoint: integration_test/web_screenshots_seed_test.dart
  fixture_dir: web_shot_fixtures

icons:
  android: "launcher_icon"
  ios: true
  image_path: "assets/logo_icon_app.png"
  remove_alpha_ios: true
  min_sdk_android: 21
  adaptive_icon_foreground: "assets/logo_icon_adaptive.png"
  adaptive_icon_background: "#E8F0FE"
  web:
    generate: true
    image_path: "assets/logo_icon_app.png"
  windows:
    generate: true
    image_path: "assets/logo_icon_app.png"
  macos:
    generate: true
    image_path: "assets/logo_icon_app.png"

splash:
  color: "#FFFFFF"
  image: assets/logo.png
  color_dark: "#000000"
  image_dark: assets/logo.png
  android_12:
    color: "#FFFFFF"
    color_dark: "#000000"
    image: assets/logo_icon.png
    image_dark: assets/logo_icon.png
  web: false

subsystems:
  items: true
  images: true
  services: true
  observability: true
  l10n: true
  debug: true
  collection: true
  acquisition: true
  monetization: true
  catalog: true
  opds: true
  viewer: true
  guidance: true
  help: true
```

### `app:`

| Key | Required | Must be | Is |
|---|---|---|---|
| `name` | yes | a lowercase Dart package name, `^[a-z][a-z0-9_]*$` | the app's pub package name, as `pubspec.yaml` declares it |
| `description` | yes | a non-empty string | the one-line pubspec and store description |
| `version` | yes | `major.minor.patch`, optional `+build` | the app version |
| `display_name` | yes | a non-empty string | the name the launcher shows: `android:label` and `CFBundleDisplayName` |
| `display_names` | yes, may be `{}` | a mapping of BCP-47 tag to name | per-locale overrides of `display_name` |
| `bundle_id` | yes | reverse-DNS | iOS `PRODUCT_BUNDLE_IDENTIFIER` for the Runner target |
| `application_id` | yes | reverse-DNS | Android `applicationId` and `namespace` |
| `channel_prefix` | yes | a non-empty string that does not end in `/` | the platform-channel namespace; the debug overlay listens on `<channel_prefix>/shake` |
| `user_agent` | yes | a non-empty string | the `User-Agent` `HttpService` signs every request with |
| `support_email` | yes | a non-empty string | where a user's support mail goes |
| `homepage` | yes | a non-empty string | the product page |
| `organization` | yes | a non-empty string, and not `com.example` | the publishing organisation, as a copyright line spells it |
| `previous_names` | no, defaults to `[]` | non-empty names, none equal to `name` | names this app has shipped under, for the leftover scan |

### `platforms:`, `scripts:`, `icons:`, `splash:`, `subsystems:`

`platforms:` lists the native projects this app ships. Every entry must be one
of `ios`, `android`, `macos`, `windows`, `linux`, `web`. The doctor checks only
the platforms listed here; one listed whose directory is missing is an error.

`scripts:` is optional and lists the test-rig facets carina owns here:
`runners` is `validate` and the build-number script, `native` is the Kotlin
and XCTest scaffolding. An entry outside that set is a schema error, which is
also what an app still declaring the retired `integration` facet gets — its
scripts are `carina test integration`'s work now. **An absent key means carina
owns nothing**: it writes no file and reports no drift, so an existing app
keeps its own scaffolding until it opts in.

`icons:` and `splash:` are the `flutter_launcher_icons` and
`flutter_native_splash` blocks, verbatim. They are carried untyped on purpose:
those two packages own their own schemas, and re-declaring their fields here
would mean releasing `carina_cli` again every time either adds an option. The
two donor apps carried byte-identical copies of both blocks — that duplication
is what moving them here removes.

`subsystems:` lists the carina facets the app initialises; a key outside the
set carina ships is a schema error, which catches a typo before the doctor
would pass it. It is **not** emitted into the generated config: an unused
subsystem is removed by tree-shaking because nothing calls its initialiser, not
by a runtime flag. The doctor reads it to check the app's dependencies.

### `tests:`

Optional, and so is every key in it: an app that declares no block gets the
defaults below, which are what a flavorless app's own runners hard-code. A key
outside the set is a schema error, so `exclude_tag` fails the parse rather than
reading as nothing and silently running every tagged test.

| Key | Default | Must be | Is |
|---|---|---|---|
| `flavor` | none | a string | the product flavor every device-bound suite builds. Absent passes no `--flavor`, which is what an app with no product flavors needs |
| `gradle_unit_task` | `:app:testDebugUnitTest` | a string | the Gradle task the native unit suite runs. An app whose product flavors delete the flavorless task names its own, e.g. `:app:testProdDebugUnitTest` |
| `integration_entrypoint` | `integration_test/all_tests.dart` | a string | the entrypoint the integration suite runs in one process |
| `device_only` | `[]` | a list of strings | the integration test files that go through `flutter drive` rather than `flutter test`, because they drive native gestures or hardware |
| `exclude_tags` | `[]` | a list of strings | the tags the unit suite drops from the run |
| `noise` | none | a string holding a regular expression | the terminal-only filter: a line it matches stays out of the live view and is still written to the run log. It is compiled at parse time, so a malformed pattern fails the config rather than a suite half an hour in |

The Xcode workspace, scheme, configuration and XCTest target are **not** keys:
they are `Runner.xcworkspace`, `Runner`, `Debug` and `RunnerTests` in every
tree carina has seen, because Flutter's own iOS scaffolding writes them. A
value becomes config when a second value exists; those four have one each, and
changing one would mean editing the Xcode project anyway.

### `run:`

Optional, and so is both its keys: an app that declares no block is launched
with no flavor and no define file, which is komiro's shape. A key outside the
pair is a schema error.

| Key | Default | Must be | Is |
|---|---|---|---|
| `flavor` | none | a string | the product flavor `carina run` builds. `--flavor` overrides it; absent passes no `--flavor` |
| `dart_define_file` | none | a string | a JSON file of dart-defines, relative to the app root, handed to Flutter as its own `--dart-define-from-file`. The file must exist, or the launch exits 2 |

`dart_define_file` is Flutter's flag and not a carina format, which is what
lets an app keep its API keys in the gitignored `dart_defines.*.json` it
already has instead of in a tracked launcher script.

### `shots:`

Optional, and so is every key in it: an app that photographs nothing declares
no block. A key outside the set is a schema error.

| Key | Default | Must be | Is |
|---|---|---|---|
| `profiles` | `{}` | a mapping of key to `{platform, match}` | the devices this app's listing shows. `platform` picks the family out of `flutter devices --machine`; `match` is a case-insensitive substring of a device's name, id or platform. `carina shots` refuses an app that declares none — carina ships no device list |
| `seed_entrypoint` | `integration_test/store_assets_seed_test.dart` | a string | the test `carina shots --seed-test` runs instead of capturing |
| `fixture_dir` | `carina_shot_fixtures` | a string | the directory inside the installed app's documents directory the contract and fixtures are staged into. The app reads the same name back on the device — `shotFixtureRoot()` from `carina_shots`, or its own helper |

The profiles are **not** in the shot contract: that file is what a website or
a listing pipeline mirrors, and it says which shots exist, not what hardware a
profile key runs on.

## `carina_l10n.yaml`

An optional file at the app root, beside `carina.yaml`. It holds the prose the
locale review needs and the seed the iOS locale step derives its UUIDs from —
the handful of values that differ between one app and the next.

It is a file of its own for two reasons. `l10n.yaml` belongs to
`flutter gen-l10n`, which rejects keys it does not know, so none of this can
live there. And none of it is app identity: nothing here reaches
`lib/carina.g.dart`, which is why it is not a block in `carina.yaml` either.

Every key is optional, and so is the file. An app that ships none gets the
defaults below. A key outside the set is a schema error, so `next-step` fails
the parse rather than reading as `next_step` and silently taking its default.

| Key | Default | Must be | Is |
|---|---|---|---|
| `review.product` | `this app's UI strings` | a string | the noun phrase naming what the review judges |
| `review.register` | `consumer app` | a string | the register a translation is judged against |
| `review.keep_untranslated` | `[]` | a list of strings | the tokens that stay in English in every locale — product names, formats, the iOS app names |
| `review.genericity_rule` | none | a string | an extra rule for framework strings, which must read as no app's in particular. Absent leaves the bullet out |
| `review.example` | none | a string | a worked example, quoted verbatim. Absent leaves the whole example block out |
| `review.next_step` | `regenerate localizations and re-run flutter test` | a string | what the operator does once a review is merged |
| `ios.lproj_seed` | none | a string | the seed every `ios/Runner/<locale>.lproj` UUID derives from. Absent means the seed must be passed on the command line |

```yaml
review:
  product: Fablum's UI strings
  register: reader app
  keep_untranslated: [Fablum, EPUB, PDF, URL, PIN]
  next_step: regenerate AppLocalizations (VS Code does this on save) and re-run flutter test
ios:
  lproj_seed: fablum-lproj-2026
```

`carina new` writes one into every app it generates: the display name filled
in, and the `ios:` block only when the app has an iOS project to provision.
Carina keeps its own copy in `packages/carina/`, which is what
`carina l10n review --prompt` renders when the commands are pointed at carina
itself (`--root .` from `packages/carina`).

## The generated config

`carina generate` writes the app's `lib/carina.g.dart` — and never writes
inside the carina package, because generated identity belongs to the app that
has an identity. Commit the file: it is source, the way `gen-l10n` output is.

```dart
// GENERATED BY carina_cli. DO NOT EDIT.
// Source: carina.yaml
// Digest: sha256:f3533296…

/// The reverse-DNS application id — `app.application_id`.
/// Carina takes it as `CarinaConfig.appId`.
const carinaAppId = 'dev.madbunnies.fablum';
…
```

| Constant | From | Carina takes it as |
|---|---|---|
| `carinaAppId` | `app.application_id` | `CarinaConfig.appId` |
| `carinaAppName` | `app.display_name` | `CarinaConfig.appName` |
| `carinaDisplayNames` | `app.display_names` | the app's own per-locale naming |
| `carinaAppVersion` | `app.version` | the app's own "about" surfaces |
| `carinaShakeChannel` | `app.channel_prefix` + `/shake` | `CarinaConfig.shakeChannelName` |
| `carinaUserAgent` | `app.user_agent` | `HttpService.userAgent` |
| `carinaSupportEmail` | `app.support_email` | the app's own support links |
| `carinaHomepage` | `app.homepage` | the app's own product links |

The app's `main.dart` then names values instead of spelling them:

```dart
void main() => runCarina(
  CarinaConfig(
    appId: carinaAppId,
    appName: carinaAppName,
    shakeChannelName: carinaShakeChannel,
    slots: CarinaSlots(home: (context) => const LibraryScreen()),
    services: [...],
  ),
);
```

**Constants, not a prebuilt `CarinaConfig`.** `CarinaConfig` requires `slots`,
whose `home` is a `WidgetBuilder` no generator can know, and it carries the
app's services, migrations and lifecycle hooks. A generated function
forwarding all of them would have to change every time `CarinaConfig` gains a
parameter, for no gain over the app writing the constructor it already writes.
`organization` and `previous_names` are not emitted at all: nothing reads them
at runtime.

Three rules make the output stable. Strings go through a Dart escaper, so a
`'` or `$` in a description cannot break the file. `display_names` is emitted
in sorted order, so two runs over the same input produce the same bytes —
`carina generate` is safe in a pre-commit hook. Declarations are wrapped where
`dart format` would wrap them, so the file passes the app's own formatting
check unedited.

**How the two packages stay in agreement.** `carina_cli` declares no
dependency on `carina`, so nothing would catch a renamed `CarinaConfig`
parameter. A fixture does instead:

- `test/cli/fixtures/generated_config_sample.g.dart` — real generator output,
  committed inside the carina package, so `dart analyze` and `flutter test`
  compile it against the live API.
- `test/cli/generated_config_compiles_test.dart` — builds a `CarinaConfig` and
  an `HttpService` from those constants. A rename breaks the carina suite.
- `packages/carina_cli/test/generate/config_emitter_test.dart` — asserts the emitter
  still produces that file byte for byte. An emitter change that does not
  compile fails on the carina side; one that compiles but drifts fails here.

## `carina doctor`

```
$ carina doctor
Carina doctor — /Users/mulev/Documents/projects/fablum

  ✗ Android applicationId does not match carina.yaml
      carina.yaml  app.application_id: dev.madbunnies.fablum
      android/app/build.gradle.kts  dev.madbunnies.fablum.beta
      fix: carina sync

  ! pubspec.yaml's flutter_native_splash block disagrees with carina.yaml
      carina.yaml owns this block; pubspec.yaml carries another copy of it.
      fix: carina sync

1 error, 1 warning
```

Every finding carries a `fix`: a diagnostic that names a problem without
naming its remedy sends the developer back to the docs, which is the failure
mode the doctor exists to remove. The exit code is 1 when any error is
present, 0 when only warnings are.

A missing `carina.yaml` short-circuits every other check — there is nothing to
compare against — and prints one actionable line instead of a cascade.

### Identity checks

| Reads | Compares against | When they differ |
|---|---|---|
| `pubspec.yaml` `name:` | `app.name` | error — fix: `carina sync` |
| `pubspec.yaml` `version:` | `app.version` | error — fix: `carina sync` |
| `android/app/build.gradle.kts` `applicationId` | `app.application_id` | error |
| `android/app/build.gradle.kts` `namespace` | `app.application_id` | error |
| `android/app/src/main/AndroidManifest.xml` `android:label` | `app.display_name` | error |
| `ios/Runner.xcodeproj/project.pbxproj` `PRODUCT_BUNDLE_IDENTIFIER` | `app.bundle_id` | error |
| `ios/Runner/Info.plist` `CFBundleDisplayName` | `app.display_name` | error |

A platform absent from `platforms:` is skipped in silence; one present whose
directory is missing is an error naming the directory.

The Xcode check reads every `PRODUCT_BUNDLE_IDENTIFIER` in the project and
requires that one target carries the declared id exactly. An identifier that
*extends* it — fablum ships `dev.madbunnies.fablum.FablumIntents` and
`dev.madbunnies.fablum.RunnerTests` beside `dev.madbunnies.fablum` — is an app
extension being correct, not drift.

### Wiring checks

| Checks | When it fails |
|---|---|
| `lib/carina.g.dart` exists | error — fix: `carina generate` |
| its `// Digest:` line is the sha256 of the current `carina.yaml` | error — fix: `carina generate` |
| with `l10n` on, `flutter_localizations` and `intl` are in `dependencies:`, unless `lib/` already imports them | error — the app's own generated `AppLocalizations` imports both |
| with `l10n` on, some file under `lib/` names `CarinaLocalizations.localizationsDelegates` or `CarinaLocalizations.delegate` | error — carina's own strings would render in English in all 51 locales, silently |
| with `l10n` on, `pubspec.yaml` sets `flutter: generate: true` | error |
| `pubspec.yaml`'s `flutter_launcher_icons` and `flutter_native_splash` blocks hold what `carina.yaml` projects into them | warning when they differ — fix: `carina sync` |

The digest comparison is what makes `carina.yaml` authoritative rather than
aspirational, and it is exact: a modification-time comparison calls a
round-tripped file stale and a restored one current.

The icon and splash row compares the block's *shape*, not its presence.
`carina sync` writes those blocks out of `carina.yaml`, so a pubspec copy that
matches is sync's own output and the doctor says nothing about it; warning on
presence told developers to delete what the tool had just written, and both
migrations hit it. A block `carina.yaml` leaves empty is silent for the other
reason: sync never writes it, so carina does not own it.

Carina's facets are seams, so no facet requires a package. What sits behind a
seam is the app's choice — `sqflite` or `sqflite_common_ffi` behind the item
store (`docs/02-architecture/item-store.md`), `carina_iap` or the app's own
`PurchaseStore` behind billing, a native `EventChannel` or a sensor plugin
behind the shake trigger (`docs/04-development/debug-tools.md`), the app's own
picker or `file_picker` for acquisition. A check that names a package per facet
reports one of those supported configurations as an error, so the doctor keeps
no such table.

The `l10n` row above is the one exception, and it is not a seam.
`flutter gen-l10n` writes `lib/l10n/app_localizations.dart` with an import of
`flutter_localizations` and one of `intl`, so a pubspec naming neither fails to
analyse whatever carina does. That is Flutter tooling the app runs on its own
files. The row is narrowed to the case no other check can see: once gen-l10n
has run, `lib/l10n/app_localizations.dart` is under `lib/` and the declared
import check below reports an undeclared `intl` with the same fix line, so this
row stands down rather than printing it twice. Before gen-l10n has run there is
no such file, and this row is the only thing that catches it. A package the
app's code imports without declaring is the next check's business.

### Declared import checks

| Checks | When it fails |
|---|---|
| a file under `lib/` has an `import`/`export` of `package:<name>/` | error unless the pubspec names `<name>` in any dependency block |

An app's code that imports a package it never declared compiles for as long
as something else in its graph happens to carry that package, and stops the
day that changes — a transitive dependency is not a contract. The check keys
on the import, never on a subsystem: a facet is a seam and requires no
package, as the wiring checks above say, so an app that enables
`observability` and reports to Sentry imports nothing of carina's and is told
nothing. `carina_firebase` and `carina_iap` are ordinary instances of this
rule rather than a pair the tool knows by name, and so is `sqflite` behind
the item store.

Both halves are read narrowly on purpose. A directive, not the package name
anywhere in the file, so a commented-out import or a doc-comment example is
not a finding. And all three dependency blocks count as declaring, because a
harness that takes a package as a `dev_dependency` and a checkout that pins
one through `dependency_overrides` both have it. The app's own package name
is never reported: a file under `lib/` reaching another by
`package:<own name>/` is the app importing itself, which no pubspec entry
covers.

One finding per undeclared package, sorted by name.

### Test-rig checks

| Checks | When it fails |
|---|---|
| every file the `scripts:` facets own carries what carina renders now | warning per file — fix: `carina sync` |

Warning, not error, and the exit code stays 0. An app may have edited its
scaffolding on purpose — a project-specific assertion in the XCTest case, an
extra line in the build-number script — and a carina release that re-renders
one of them would otherwise turn `carina doctor` red for every app that has
not re-synced — a red the app did nothing to earn is a red people stop
reading. The same reasoning the icon and splash row above applies to a block
`carina sync` owns.

`validate` is the one a warning here is usually worth acting on: it is placed
and never edited, so a difference means this app is running a runner carina no
longer ships.

The fix is always `carina sync`: the files are rendered from the brick, so
there is nothing to hand-edit back into shape. A file the app does not have at
all is reported the same way, as the facet declaring something that is not on
disk.

An app whose `carina.yaml` has no `scripts:` key is silent here — carina owns
no script in it, so it has nothing to say.

### Stale identity checks

| Checks | When it fails |
|---|---|
| every artifact `StaleIdentityScan` reports | warning per artifact — fix is the scan's own fix line |

The scan is the one `carina sync` runs. Before this check existed the doctor
was silent here: sync named a leftover and the doctor, run a second later,
printed `no problems found`.

The two read the same tree at different moments. Sync scans after its own
writers, so it lists only what it could not fix; the doctor scans before them,
so it also names leftovers in files sync owns — a Linux runner or a `.plist`
still carrying a previous identity. Those go away on the next `carina sync`.
What survives one is the developer's to resolve, which is what the artifact's
own fix line is for.

Warning, never error. `SyncReport.exitCode` gives the reason and the doctor
keeps it: a leftover is a developer's decision, not a failure. An `.iml` may
be open in an IDE, and an orphan Kotlin directory holds real source whose
`package` declaration has to move with it, so neither command deletes
anything and the exit code stays 0.

An app generated before carina packaged its Android unit test still carries
the flat `android/app/src/test/kotlin/MainActivityTest.kt`, and reads:

```
  ! android/app/src/test/kotlin
      holds no package, and the application id is com.example.demo_app
      fix: move the sources to test/kotlin/com/example/demo_app and update their package declaration
```

`carina sync` prints the same path, the same detail and the same fix for that
artifact, under its `stale,` heading. `docs/04-development/sync.md` lists what
the scan looks for.

### Toolchain checks

| Reads | Compares against | When they differ |
|---|---|---|
| `.fvmrc` | the Flutter version carina supports | error — missing file included |
| `pubspec.yaml` `environment.sdk` | the Dart constraint carina supports | error |
| `pubspec.yaml` `environment.flutter` | `>=` the supported Flutter version | error, the missing key included |
| `pubspec.lock` | — | never read; a resolution artefact is not a declaration |
| every `subosito/flutter-action` step in `.github/workflows/*.yml` | `flutter-version-file: .fvmrc` and nothing beside it, or the supported Flutter version | error, naming the file and the step's line |

Carina supports one Flutter version at a time and says so as data, in
`carina_cli`'s `SupportedToolchain`. A test in carina's own suite compares that
constant with carina's `.fvmrc` and with the `environment:` block of every
pubspec in the repository, so the number the doctor holds an app to is the
number carina itself is built with.

The version lives in `.fvmrc`, and `environment.flutter` repeats it in pub's
vocabulary. The doctor wants both: `carina sync` writes the floor whether or
not the app already declares one, so an app missing the key would otherwise
read clean and still come back changed from the next sync. An app that carries
the key has to carry the right one, or pub resolves against a Flutter carina
does not support.

`pubspec.lock` is never read. It records what an app got, not what it
declares. A CI step reading `flutter-version-file: .fvmrc` is correct whatever
the file holds — when the file itself is wrong, the first row above has
already said so, once instead of once per job. It has to read the file and
nothing else: sync removes a `flutter-version:` or `channel:` from the same
step, so one left beside the file reads clean and comes back changed from the
next sync. Any other version file is an error too: `.fvmrc` is the file sync
writes, and `pubspec.yaml` hands the action the `>=` floor, which it refuses
to install from.

These checks read and compare. Nothing in `carina doctor` writes.

## `carina sync`

```
$ carina sync
Carina sync — /Users/mulev/Documents/projects/fablum

linux/runner/my_application.cc
  gtk_header_bar_set_title, gtk_window_set_title
macos/Runner/Configs/AppInfo.xcconfig
  PRODUCT_COPYRIGHT

stale, sync reports these and changes none:
  fablum.iml — is named for fablum, and this app is komiro
      fix: delete it; the tool that generated it writes a new one
```

Writes the identity `carina.yaml` declares into `pubspec.yaml` and the six
native projects, then reports the leftovers it cannot fix. It writes the
supported toolchain too: the `.fvmrc` pin, the pubspec's `environment:` block,
and every `subosito/flutter-action` step, which it points at
`flutter-version-file: .fvmrc` instead of a version literal. It also writes the
test-rig files `scripts:` declares — `validate`, the build-number script and
the native Kotlin and XCTest sources — and leaves the scripts executable, while
never writing `validators.conf`, whose rows are the repo's own decision.
Running it twice changes nothing the second time, and
`--dry-run` exits 1 when a tree has drifted, which is what CI gates on. The
full key map, the test-rig facet table, the idempotency rule and the three
stale detectors are in [sync.md](sync.md).

## `carina new`

```
$ carina new reading_room --org dev.example --store --viewer
Created reading_room: 22 files from the carina_app brick, on top of flutter create.
  cd reading_room && ./validate run phase-exit
```

Scaffolds an app that boots, with the subsystems named on the command line
and no import of the ones that were not. It shells out to `flutter create`
for the platform projects, renders the `carina_app` brick over them, syncs the
identity it just wrote, and leaves the tree resolved and formatted — so the
generated app passes its own `./validate run phase-exit` as its first act.
The full option surface, the brick's variables and the list of what it
deliberately does not do are in [new.md](new.md).

## `carina shots`

```
$ carina shots --locales en,de
iphone: copied 12 PNG(s) to build/store_assets/1.2.0
android: copied 12 PNG(s) to build/store_assets/1.2.0
```

Photographs the app in every locale a store lists it in, profile by profile —
or one branch per platform under `--parallel`, never two profiles of one
platform at once: resolve the device, stage the fixtures, freeze the status
bar at 9:41, drive the capture, deliver the PNGs and fail on a shot the
contract expected but the run did not produce. The app declares what to
photograph in `integration_test/store_assets/shots.json`; carina ships no
shot, no scene and no locale set. It needs a booted device or simulator, and
the app's harness package `carina_shots` as a `dev_dependency`. A flavored
app is installed and driven with its own `prod` flavor — carina reads the
flavors the native projects declare — and `--flavor` names one for an app
whose flavors are named otherwise. `--seed-test` swaps the capture for the
app's own `shots.seed_entrypoint`, which is the mode
for writing a fixture rather than shipping one. The contract format, the six
seams of the capture loop and every flag are in
[store-assets.md](store-assets.md).

## `carina run`

```
$ carina run
Device:  Pixel 8 • 4A1B2C3D • physical
Log:     /Users/mulev/Documents/projects/fablum/test_logs/debug_output/20261107_094512.log
```

Launches the app's debug build on a device and keeps the session on a real
terminal, so `flutter run`'s single-key commands — `r` reload, `R` restart,
`q` quit — keep working while every byte is also written to the transcript
named above. It picks the device the same way every other carina command
does: physical first, then a running virtual device, then a stopped one, with
a prompt when several are attached and a terminal to ask on.

| Flag | What it does |
|---|---|
| `-d`, `--device <id>` | Launch on this device id, skipping the ordering and the prompt. |
| `--flavor <name>` | Build this flavor, overriding `carina.yaml`'s `run.flavor`. |
| `--dart-define KEY=value` | Passed to `flutter run` verbatim. Repeatable; the values land in the order given, after `run.dart_define_file`. |

`script(1)` opens the transcript at launch and records the whole session,
whichever device it runs on. A session leaves that one `<stamp>.log` in
`test_logs/debug_output/` and nothing beside it: carina passes the app no log
directory, so no device is asked to write a file of its own.

When the session ends, carina rewrites the transcript as plain text.
`script(1)` records every byte the terminal received, and `flutter run` sends
plenty that only make sense on a screen: a spinner that backspaces over itself
ten times a second, color codes around warnings, and a carriage return plus an
erase before each line that replaces the spinner. carina replays those bytes
the way the terminal did and keeps what ended up on screen, so the file opens
cleanly in an editor and pastes into a bug report as is. It does this whether
the session exits cleanly, fails or is stopped with Ctrl-C. A session killed
outright, by SIGKILL or by closing the terminal window, ends before carina gets
the chance, and that one transcript stays raw; `cat` it in a terminal and it
still displays correctly.

Add `test_logs/` to the app's `.gitignore`.

The session runs under BSD `script(1)`, which **makes the command macOS-only
today**: `flutter run` enables its keys only on a terminal, `inheritStdio`
hands the terminal through but gives carina no bytes to tee, and any piped
mode takes the keys away. A non-Darwin host gets an explicit refusal naming
the util-linux form rather than a confusing failure. Exit 1 for a host carina
cannot launch on, no device, or a device id nothing matches; exit 2 for a
missing `carina.yaml`, a schema error, or a `run.dart_define_file` that names
a file that is not there. Otherwise the exit code is `flutter run`'s own, with
a Ctrl-C reported as 130.

An app whose Gradle declares product flavors and whose `run:` block names none
fails the build with "Gradle build failed to produce an .apk file" — name the
flavor in `run.flavor`, or pass `--flavor`.

## `carina devices`

```
$ carina devices
Carina devices — /Users/mulev/Documents/projects/fablum
  android — 2 attached
    → Pixel 8 • 4A1B2C3D • physical   taken: physical device
      sdk gphone64 arm64 • emulator-5554 • emulator (running)
  ios — 1 attached
    → iPhone 16 Pro • B1C2D3E4-… • simulator (booted)   taken: running virtual device
  AVDs — start one with --android-device <name>: Pixel_7_API_35
```

Prints the devices carina would run this app's suites on, one section per
mobile platform `carina.yaml` declares, with `→` marking the one an
unattended run would take and naming the tier that won it — physical device,
then running virtual device, then stopped virtual device. It changes nothing
while answering: no simulator is booted, no emulator is started.

| Flag | What it does |
|---|---|
| `--platform <android\|ios>` | List one platform. Default: every mobile platform the app declares. |
| `--json` | Emit the listing as JSON and nothing else, for a CI step to read. |

Exit 1 when the scan failed or a declared platform has no device — a green
`carina devices` must not disagree with the `carina test` that is about to
fail on the same tree. Exit 2 for no `carina.yaml`, a schema error, or a
`--platform` the app does not declare. The scan, the three tiers, the escapes
from them, the boot rules and the prompt are in [devices.md](devices.md).

## `carina test unit`

```
$ carina test unit

▶  Unit / widget tests
$ flutter test --no-pub --exclude-tags capture
00:31 +412: All tests passed!
✔ Unit / widget tests passed in 47s
```

Runs the app's Dart unit and widget tests, and never runs a bare
`flutter pub get`. A `pubspec.lock` git tracks is resolved with
`--enforce-lockfile`, which fails loud on drift instead of silently
downgrading a dependency under the wrong SDK; an untracked one is not
resolved at all — resolving a library package cascades into sibling packages
and rewrites the locks *they* track — so the command refuses and says so
unless `.dart_tool/package_config.json` is already there. The suite itself
then runs with `--no-pub`, so nothing can mutate a lock on the way.

Two [`tests:`](#tests) keys reach this command: `exclude_tags` becomes a
single `--exclude-tags` value, joined with `||` because `flutter test` reads
that option as one boolean selector rather than collecting repeated flags;
`noise` filters the **terminal** stream only. Every byte a suite prints lands
in `test_logs/unit/run_<stamp>_<pid>/unit.log` whether it matched or not.

| Flag | What it does |
|---|---|
| `--verbose`, `-v` | Stream the suite's full output instead of filtering the app's own log noise from the terminal. |
| `--coverage` | Write `coverage/lcov.info`, which is what the codecov step in CI uploads. |

Exit 0 when the suite ran and passed, 1 when it failed or could not run —
a refused resolution is a failure, not a skip — and 2 when the invocation is
wrong: no `carina.yaml` under `--root`, or a `carina.yaml` that does not
parse. Exit 130 on a Ctrl-C, with `flutter test` and everything below it
signalled deepest first.

The suite's child is bounded: after **45 minutes** its process tree is killed
and the suite reports `‣ SKIP … (timed out after 45m 0s …)` and exits 1,
because a suite that was killed produced no result. The limit is not a
`carina.yaml` key — see [`carina test native`](#carina-test-native) for the
one suite that takes a different number.

## `carina test native`

```
$ carina test native --skip-ios
BUILD SUCCESSFUL in 4s
✔ Android — :app:testDebugUnitTest passed in 12s
‣ iOS — skipped (--skip-ios)
```

Runs the platform-native unit tests that live outside `flutter test`: Android's
Kotlin/JVM tests behind a Gradle task, and iOS's Swift XCTest cases behind
`xcodebuild`. Neither branch needs a physical device. Android's tests run on
the JVM, so they need a JDK 17+ and nothing else; the iOS branch is
**simulator-bound** — `xcodebuild test -destination id=<udid>` addresses a
simulator, so a connected iPhone is not eligible and `--ios-device` takes a
**simulator udid**. A simulator that is shut down is booted, and put back the
way it was found: one carina booted is shut down afterwards, and one that was
already up is re-booted if `xcodebuild` tore it down on its way out.

The iOS branch builds before it tests — `flutter build ios --simulator
--debug`, at the same `Debug` configuration as the test run. That build is
mandatory, not an optimization: XCTest runs whatever bundle the derived data
holds, so without it a changed test file is silently tested against a stale
one.

The JDK is resolved in five stages, first hit wins: `--java-home`, then
`$JAVA_HOME`, then `/usr/libexec/java_home -v 17+`, then the JetBrains Runtime
Android Studio bundles, then the `java` on `PATH` resolved through its
symlink. `--java-home` is **authoritative** — a path that is not a JDK 17+
fails the run rather than falling through to a JDK nobody named. The JDK is
never asked for. The simulator is: with several booted and a terminal
attached, the command asks which one before either branch starts — see
[the prompt](devices.md#the-prompt). Without a terminal, as in CI or an
agent's `./validate`, it takes the first.

One [`tests:`](#tests) key reaches this command: `gradle_unit_task`, the task
the Android branch runs. Every byte both branches print lands in
`test_logs/native/run_<stamp>_<pid>/`, one file per step, together with the
command line that produced it. The terminal gets far less: the build and test
verdicts the tools print, because Gradle and `xcodebuild` bury the result
under UP-TO-DATE tasks and code signing, plus one summary line per branch.
`--verbose` streams everything instead.

| Flag | What it does |
|---|---|
| `--skip-android` | Leave the Android branch out. A skip you asked for: exit 0. |
| `--skip-ios` | Leave the iOS branch out. A skip you asked for: exit 0. |
| `--rerun` | Force a clean Android rebuild: `clean` plus `--rerun-tasks`, so nothing is reported UP-TO-DATE and the tests run against a fresh build. `--no-rerun` is the default, and it is what a per-phase validator row wants — Gradle answers UP-TO-DATE on an unchanged tree, which is what makes the row affordable every phase. A finalize row wants the clean rebuild: it is the only mode that guarantees the tests actually executed. |
| `--java-home <path>` | Use this JDK instead of detecting one. A path that is not a JDK 17+ fails the run. |
| `--ios-device <udid>` | The simulator to test on, instead of picking or asking. Taken unchecked — you named it. |
| `--ios-class <Class>` | Run one XCTest class, e.g. `CarPlayMediaIntentHandlerTests`, instead of the whole `RunnerTests` target. |
| `--parallel` | Run the Android and iOS branches concurrently. Only when both are actually running; with one skipped there is nothing to overlap, so the run stays serial and the live view stays untagged. |
| `--verbose`, `-v` | Stream every line both tools print instead of the signal lines. |

Exit 0 when every branch asked for ran and passed, including a run where both
were skipped on purpose — that run reports the suite itself as a skip, never
as a pass, because it proved nothing. Exit 1 when a branch failed **or could
not run** — no JDK, no Gradle wrapper, no Xcode, no simulator, a non-macOS
host: each of those is an environment failure, and `--skip-android` and
`--skip-ios` are the only skips worth 0. Exit 2 when the invocation is wrong:
no `carina.yaml` under `--root`, or one that does not parse. Exit 130 on a
Ctrl-C, with Gradle, `xcodebuild` and their children signalled deepest first.
A failing branch neither masks nor short-circuits the other — both run, and
both are reported.

A native branch gets **90 minutes** rather than the 45 every other suite
takes: fablum's native suite passes in 27m 46s with Gradle cache reuse, and
the clean rebuild `--rerun` forces is longer by an amount nobody has timed.
Neither number is a `carina.yaml` key.

## `carina test integration`

```
$ carina test integration --all-devices --parallel
✔ Android — Pixel 8 — integration_test/all_tests.dart passed in 4m 12s
✔ iOS — iPhone 16 Pro — integration_test/all_tests.dart passed in 5m 08s
All requested suites ran and passed.
```

Runs the device-bound suite on every device this invocation resolved, two
phases per device: `flutter test` over the whole
[`integration_entrypoint`](#tests) in one build and one install, then one
`flutter drive` per [`device_only`](#tests) entry for the gestures and
hardware a `flutter test` run on a device cannot reach. Dependencies resolve
exactly once per invocation, ahead of any device work, and both phases run
`--no-pub`.

Devices come from one scan, filtered to the platforms `carina.yaml` declares
and ordered **physical → running virtual → stopped virtual**. With no flags
that takes one device per declared platform — the phone rather than whichever
simulator happened to be awake. A virtual target that is not running is
started **before any build**, because booting after one spends the build on a
device that cannot receive the app.

A declared platform with no device **fails the run**. That is the whole point
of the command: `--skip-android` and `--skip-ios` are the only skips worth
exit 0, and every other unrun suite says what makes the next run work. The
app's on-device state is cleared before each device's first phase, and Android
gets one more `pm clear` afterwards — the reasons for both, and for the
asymmetry, are in
[`05-testing/integration-tests.md`](../05-testing/integration-tests.md).

Three [`tests:`](#tests) keys reach this command — `flavor`,
`integration_entrypoint` and `device_only` — plus `noise`, which filters the
live view only. Every byte lands in
`test_logs/integration/run_<stamp>_<pid>/`, one file per device per phase.

| Flag | What it does |
|---|---|
| `--device <id>` | Run on this device id. Repeatable, kept in the order named, and it wins over auto-selection. An id that is not attached is an environment failure, not a usage error. |
| `--all-devices` | Run on every attached non-desktop device of a declared platform. Contradicts `--device`: passing both is exit 2. |
| `--android-device <id>` | The Android device to take instead of auto-selecting one. |
| `--ios-device <id>` | The iOS device or simulator to take instead of auto-selecting one. |
| `--skip-android` | Leave Android out. A skip you asked for: exit 0. |
| `--skip-ios` | Leave iOS out. A skip you asked for: exit 0. |
| `--file <path>` | Run only this file, on every platform that is not skipped. A bare filename resolves against the entrypoint's own directory; a path is taken as given. A file that is also a `device_only` entry is driven. |
| `--clean` | Delete `integration_test/failures/` and `test/failures/` before the run. |
| `--parallel` | Run the Android and iOS branches concurrently — never one branch per device, because two builds of one platform share a build directory. Each branch gets its own summary log and a `[android] `/`[ios] ` tag on the live view. |
| `--verbose`, `-v` | Stream every line flutter prints instead of the filtered view. |

Exit 0 when every requested suite ran and passed. Exit 1 when a suite failed
**or could not run** — a declared platform with no device, a simulator that
would not boot, a `--device` id that is not attached, a refused dependency
resolution. Exit 2 when the invocation is wrong: `--device` with
`--all-devices`, **`--skip-android` together with `--skip-ios`**, a `--file`
that is not there, `device_only` entries with no
`integration_test_driver.dart` at the app root, or no `carina.yaml` under
`--root`. Exit 130 on a Ctrl-C, with every device child signalled deepest
first.

Skipping both platforms leaves this command nothing to run, so it is a usage
error rather than a green run: a `validators.conf` row that checks nothing
must not report success. Under [`carina test all`](#carina-test-all) the same
pair is a legitimate invocation — the unit suite still runs — and both device
suites report a suite-level skip.

When a run does nothing, it says so rather than claiming an all-clear:

```
No suite ran — Android: explicitly skipped; iOS: explicitly skipped. This run proved nothing.
```

## `carina test all`

```
$ carina test all --skip-integration --no-rerun
Project:   /app
Logs:      /app/test_logs/all_tests/run_20261107_094112_84213
✔ Unit / widget tests passed in 47s
✔ Android — :app:testDebugUnitTest passed in 12s
✔ iOS — xcodebuild test (RunnerTests) passed in 2m 31s
‣ Integration tests — skipped (--skip)

  Summary
  ✔ PASS  Unit / widget tests     47s
  ✔ PASS  Native unit tests       2m 44s
  ‣ SKIP  Integration tests       (--skip)

  Total wall time: 3m 31s
  Logs:            /app/test_logs/all_tests/run_20261107_094112_84213/
ALL RUN SUITES PASSED: Unit / widget tests, Native unit tests
```

Runs the three suites above in one invocation, **fastest first** — unit, then
native, then integration — and prints one consolidated verdict. It spawns
nothing of its own: it decides which suites run, hands each the flags it
implements, resolves dependencies **once** for the whole run, and gives every
suite the same run directory under `test_logs/all_tests/run_<stamp>_<pid>/`.

The suites are serial. `--parallel` is about the platform branches *inside* a
suite, never the suites themselves: they contend for the same simulator and
the same Gradle daemon, so two at once is slower and flakier than one after
the other. A failing suite does not stop the ones after it — one run tells
you everything that is broken — unless `--fail-fast` says otherwise, and the
suites that never got their turn are `SKIP (fail-fast)` rows rather than
silence.

| Flag | What it does | Reaches |
|---|---|---|
| `--skip-unit` | Leave the Dart unit and widget tests out. | selection |
| `--skip-native` | Leave the Kotlin and Swift unit tests out. | selection |
| `--skip-integration` | Leave the device-bound suite out. | selection |
| `--unit-only` | The two matching `--skip-*` flags, spelled shorter. They compose rather than override, so `--unit-only --skip-unit` excludes everything — and that is exit 2. | selection |
| `--native-only` | As above, keeping the native suite. | selection |
| `--integration-only` | As above, keeping the integration suite. | selection |
| `--skip-android` | Skip Android wherever it appears. | native, integration |
| `--skip-ios` | Skip iOS wherever it appears. | native, integration |
| `--android-device <id>` | The Android device to run the integration suite on. | integration |
| `--ios-device <udid>` | The simulator XCTest tests on and the iOS device the integration suite runs on. | native, integration |
| `--ios-class <Class>` | Run one XCTest class instead of the whole `RunnerTests` target. | native |
| `--no-rerun` | Reuse Android's Gradle build cache. The default here is the **clean** rebuild — `clean` plus `--rerun-tasks` — which is the opposite of `carina test native`'s default and matches the orchestrator fablum ships. | native |
| `--clean` | Delete `integration_test/failures/` and `test/failures/` first. | integration |
| `--fail-fast` | Stop after the first failing suite instead of running them all. | orchestrator |
| `--parallel` | Run a suite's Android and iOS branches concurrently. | native, integration |
| `--verbose`, `-v` | Stream full tool output for every suite. | all three |

`--device`, `--all-devices`, `--file` and `--java-home` are deliberately not
here: they belong to the subcommand that implements them, which is where a
`validators.conf` row that needs one calls it directly.

Exit 0 when every suite that ran passed, 1 when one failed or could not run,
2 when the invocation is wrong — every suite excluded by flags, no
`carina.yaml` under `--root`, or one that does not parse — and 130 on a
Ctrl-C, which kills every live child and its descendants before returning
and starts none of the suites still queued behind it. Interrupting a three
suite run during the first one ends the run, rather than killing that suite
and moving on to the next two.

`--skip-android --skip-ios` is **not** exit 2 here, unlike at the leaf
commands: the unit suite has no platform branches, so it still runs and the
invocation still checks something. The two device suites report what they
actually did:

```
  ✔ PASS  Unit / widget tests     47s
  ‣ SKIP  Native unit tests       (Android: --skip-android; iOS: --skip-ios)
  ‣ SKIP  Integration tests       (Android: explicitly skipped; iOS: explicitly skipped)
ALL RUN SUITES PASSED: Unit / widget tests
```

When *every* suite skips, the verdict reads `NO SUITE RAN` and the exit code
is 1. `ALL RUN SUITES PASSED` over an empty list would be a pass nothing
earned, and a `validators.conf` row whose flags exclude everything is a row
that checks nothing — worth a red build rather than a silent green one.

The orchestration rules, the log layout and the `validators.conf` rows an app
should carry are in
[`05-testing/running-tests.md`](../05-testing/running-tests.md).

## `carina check static`

```
$ carina check static
→ .: 1018 Dart files

▶  format .
$ dart format --output=none --set-exit-if-changed packages/carina_cli/bin/carina.dart …
Formatted 1018 files (0 changed) in 6.8 seconds.
✔ format . passed in 7s

▶  flutter analyze .
$ flutter analyze --fatal-infos --fatal-warnings
No issues found! (ran in 32.4s)
✔ flutter analyze . passed in 38s
```

Formats the `.dart` files under the package that git either **tracks** or
does not **ignore**, then analyzes the package with the tool its pubspec
calls for. The two steps short-circuit: a formatting difference ends the run
before the analyzer is spawned, which is what the `format && analyze` shell
row this replaces already did.

The formatter is handed a file list rather than `.` because `dart format`
honours no exclude mechanism — not `analyzer:`, not `formatter:`. On fablum,
`dart format .` descended into the 834 vendored SwiftPM files Flutter clones
into `build/ios/SourcePackages` and reformatted 570 of them. What keeps those
out is `git ls-files --exclude-standard`: `build/` is gitignored, so a new
source file that is merely uncommitted is still checked while vendored Dart
stays out. Paths with a dotted segment are dropped on top of git's answer, so
the mustache templates under `packages/carina_cli/.bricks/` never reach a formatter
that exits 65 on them, and so is a tracked path with no file on disk, which
is a deleted file rather than a formatting defect.

The analyzer is chosen per package: `flutter analyze` when any entry in
`dependencies:` or `dev_dependencies:` resolves to `sdk: flutter`, and
`dart analyze` otherwise. That is one rule rather than a list of package
names — `flutter`, `flutter_test`, `flutter_localizations` and
`integration_test` all resolve the same way. This repo is the mixed case:
`packages/carina` needs `flutter analyze`, `packages/carina_cli` needs
`dart analyze`.
Formatting never branches; `dart format` is an SDK-level operation and is used
for both.

Strictness has no toggle. The analyzer always runs
`--fatal-infos --fatal-warnings`, because a gate its subject can relax proves
nothing — and fablum and komiro already enforce exactly that in CI while their
local rows do not, which is drift a phase can pass and a merge check cannot.

A package with a `carina.yaml` is an app, and before anything is formatted its
`lib/carina.g.dart` must exist and carry the digest of the manifest on disk —
the same check `carina doctor` makes. An app that edits `carina.yaml` without
running `carina generate` still compiles the old values, so the gate fails
with exit 1 and `fix: carina generate`. Packages without a `carina.yaml`,
carina's own among them, skip it.

| Flag | What it does |
|---|---|
| `--package <dir>` | Check this package directory, relative to `--root`. Repeatable, visited in the order given. Default: the root itself. |
| `--root <dir>` | The app directory to operate on, as for every carina command. An app with `carina_cli` as a dev dependency runs `dart run carina_cli:carina --root . check static`. |

Exit 0 when every package is clean, 1 when the generated config is stale or a
tool reported a difference or an issue, and 2 when the invocation itself is
wrong — a `--package` that is not
there, a directory with no `pubspec.yaml`, a package with no `.dart` file the
gate can read, or a `git ls-files` that failed. The third of those is a
positive control: a gate that checks nothing must not report success. Every
byte a tool printed lands in `test_logs/static/run_<stamp>_<pid>/`.

What `validators.conf`, `validate` and `ledger` are, and which of them is
human-owned, are in
[`05-testing/validators.md`](../05-testing/validators.md).

## `carina l10n update`

```
$ carina l10n update translations.json
  MISSING  app_zz.arb
        OK  app_de.arb: +1 added, ~1 updated
        OK  app_fr.arb: =1 unchanged

Done — 1 added, 1 updated, 1 unchanged.
```

Upserts translated strings into the app's locale ARB files. The payload is
`{"de": {"keyName": "translated value"}}` — one object per locale, one entry
per key — read from the file named on the command line, or from stdin when
that argument is `-`. A key the ARB already holds with the same value is left
alone, a key holding something else is overwritten where it sits so key order
survives, and a key that is absent is appended at the end. Where the files
live and what they are called comes from the app's `l10n.yaml`, so the same
command serves a `carina_`-prefixed tree and an `app_`-prefixed one with no
flag to say which.

`--delete` switches the payload to `{"keys": ["keyName"]}` and removes every
key it lists from every ARB under the ARB directory, the English template
included — a key retired from the app is retired everywhere, which is the
point of the mode. A key listed twice is removed once and counted once.

`--dry-run` reports the same counts under a `DRY-RUN` label and writes
nothing. It exits 0 whether or not anything would move, unlike
`carina sync --dry-run`: this previews a payload an operator is about to
apply, so a non-zero exit means the run failed, not that it found work.

A file is written only when its content actually moved, so a payload that is
already current leaves the bytes — indentation included — exactly as they
were. A locale with no ARB file on disk prints `  MISSING  <filename>` and is
skipped rather than created: adding a locale is a project decision, not one a
translation payload gets to make.

Exit 2 means the run stopped before touching any ARB: no payload argument, no
`l10n.yaml` or a malformed one, a payload file that does not exist, a payload
that is not JSON, or a payload of the wrong shape. The message names which.

## `carina l10n review`

```
$ carina l10n review --list
{
  "pending": [
    "ar",
    "be"
  ],
  "done": [],
  "pendingCount": 2,
  "doneCount": 0
}
```

Reports which locales still need a translation review. A locale is done once
`l10n_reviews/<locale>.json` exists; `--force` ignores those files and
`--only de,fr` narrows the run. A locale with no ARB is reported on stderr as
`MISSING-ARB` and counted in neither bucket, so the JSON on stdout stays
parseable. `--list` reads the tree and writes nothing to it.

`--prompt de` prints the brief for one language: the English strings, their
descriptions from the template ARB, the German translation, and the absolute
path to write the verdict to — `<app root>/l10n_reviews/de.json`, a directory
the command creates once the brief has rendered. The product-specific lines in
that brief come from `carina_l10n.yaml`; everything else is the same text in
every app. Exit 1 means the brief was not printed: the locale has no ARB, or
it has one and no entry in the language table, which is how a typo in a
filename is caught before an agent spends a session on it. Passing two modes,
or none, is a usage error and exits 64.

`--summary` rolls the review files up into one JSON object on stdout:
`reviewed`, `ship_ready` and a `locales` list with one row per locale. It
reads `l10n_reviews/<locale>.json` and no ARB, so a locale whose review exists
and whose ARB does not still gets a row. A locale with no review file reads
`{"locale": "fr", "status": "missing"}`, and a review that is not valid JSON
reads `status: "parse_error"` with the error text beside it. `reviewed` counts
the locales whose verdict is not null — a `false` verdict was still reviewed —
and `ship_ready` counts only the ones that are literally `true`.

`--apply` merges the accepted rewrites from those reviews into each locale's
ARB and reports what moved: `appliedCount`, `applied`, `skippedCount`,
`skipped` and the `next_step` string from the app's `carina_l10n.yaml`. A file
is written only when a value actually changed, so a second run reports zeroes
and leaves the bytes alone. Key order, `@@locale` and every `@key` metadata
block survive the merge untouched.

Two refusals are reported rather than written. `key_not_in_arb` means the
review suggested a key that locale's ARB does not hold — usually a key renamed
or retired since the brief was generated. `placeholder_mismatch` means the
suggestion opens a different set of `{placeholder}` tokens than the English
source does, which is how a rewrite that drops `{title}` is caught before it
reaches a release. Both carry the locale and the key, and the mismatch row
carries both sorted token sets. Neither is a failure: both modes exit 0
whatever they find, and a caller reads `skippedCount` to see the refusals.

## `carina l10n ios`

```
$ carina l10n ios --dry-run
project.pbxproj unchanged
```

Provisions the app's `ios/Runner`: it reads `CFBundleLocalizations` from
`Info.plist`, creates an empty `<locale>.lproj/InfoPlist.strings` and
`<locale>.lproj/Localizable.strings` for every locale but `en`, and wires both
into `project.pbxproj` — `knownRegions`, one file reference per locale, a
variant group per resource, the Runner group and the Resources build phase. A
strings file that already has content is never rewritten; the app owns what
goes in it.

`--dry-run` writes nothing and prints either `project.pbxproj would change` or
`project.pbxproj unchanged`, exiting 0 either way. A real run prints nothing
and writes `project.pbxproj` only when the bytes moved.

`--seed` is the UUID seed the project's ids derive from, defaulting to
`ios.lproj_seed` in [`carina_l10n.yaml`](#carina_l10nyaml). It must be the one
the app provisioned under. A seed that does not reproduce the ids the project
already carries is refused before anything is written: the run exits 2 and
prints, per mismatched object, the UUID on disk and the UUID the seed computes.
Nothing recovers the real seed from a UUID — an id is an md5 prefix — so the
fix is to set `ios.lproj_seed` to the seed the app provisioned under, or to
pass `--seed`.

Adding a locale to `CFBundleLocalizations` and running again wires that locale
everywhere, variant groups included, so the new strings files are built. Children
already in a group keep the order Xcode left them in, and a locale dropped from
`CFBundleLocalizations` is never removed from the project.

## `carina l10n ios-strings`

```
$ carina l10n ios-strings --dry-run car_strings.json
  DRY-RUN  de.lproj/Localizable.strings: +0 added, ~1 updated
  DRY-RUN  fr.lproj/Localizable.strings: +0 added, ~0 updated

[dry run] Done — 0 added, 1 updated.
```

Fills in the tables `carina l10n ios` creates empty. It takes the same
`{"locale": {"key": "value"}}` payload `l10n update` takes, from a file or from
`-` for stdin, and upserts each locale's keys into
`ios/Runner/<locale>.lproj/Localizable.strings`. These are the strings native
code reads through `NSLocalizedString` — a CarPlay or widget surface that runs
before Flutter does — not the ARB strings the Dart UI uses.

Keys are matched exactly: a key the table does not have is added, a key holding
a different value is updated, a key already holding the requested value is
neither. A table nothing moved in is left on disk byte for byte. A table that is
rewritten comes back key-sorted, one `"key" = "value";` per line, and anything
that was not a pair — a comment, a blank line — is dropped, because the parser
only reads pairs.

The locale is the `.lproj` directory name, which is not always the ARB locale
code: iOS writes `zh-Hans` where the ARB is `zh`. Payloads come from the app,
which is where that mapping belongs. English is the development region and
resolves to the `NSLocalizedString` key itself, so a payload normally carries no
`en` block; one that does is written like any other locale.

`--dry-run` counts the same way and writes nothing. Both modes exit 0; the
failures are a payload that is missing, is not JSON, or is not shaped
`{"locale": {"key": "value"}}`, each of which prints one line and exits 2.

## Working on carina_cli

```sh
cd packages/carina_cli
dart pub get
dart test
dart run bin/carina.dart --help
```

`packages/carina_cli/analysis_options.yaml` is carina's profile with its base
swapped: `package:lints/recommended.yaml` instead of
`package:flutter_lints/flutter.yaml`, because every Flutter-only rule in the
latter — `use_key_in_widget_constructors`, `avoid_print` and the rest — has no
subject in a package with no widgets and a console for a user interface. Every
other rule carina enables is enabled here, strict casts, inference and
raw-types included.

The repo's `validators.conf` runs `carina check static` from the repo root —
its own CLI, gating itself. That formats the `.dart` files git tracks or does
not ignore, and then runs `dart analyze --fatal-infos --fatal-warnings` over
the whole checkout: the workspace root pubspec declares no Flutter
dependency, so the analyzer is `dart`, and it covers every package —
`packages/carina_cli/` once it has been through `dart pub get`. The repo's
test row runs `cd packages/carina && flutter test`, which does not reach this
package. Run `dart test` here when you change it.

### Starting child processes

Every child process the CLI starts goes through `lib/src/proc/`, and
`Process.start` appears nowhere outside it. `ProcessStarter` is the seam —
`Process.start` satisfies it, and a suite passes
`test/helpers/recording_process_starter.dart` instead and reads back the argv,
the streamed output and the exit code without spawning anything.

- `ProcessHost` starts children and keeps the live ones signallable.
  `terminateAll` walks each child's descendants deepest first, because
  `flutter` is a shell script whose Dart snapshot is a grandchild and
  signalling the parent alone leaves the compiler running. A Ctrl-C resolves
  `interrupted` to 130. Call `dispose()` when the command is done: a listened
  signal stream keeps the VM alive.
- `capture` runs a one-shot probe and returns its whole output. A tool that is
  not installed comes back as a non-zero exit code with the OS message in
  `stderr`, never as a thrown `ProcessException` — every caller is asking
  whether something is there. It is bounded by `captureDeadline` (two
  minutes) and kills the tree on expiry: every run opens with a probe, and
  `flutter devices --machine` hangs when an orphaned `flutter_tester` from an
  earlier run is still alive. The suite deadlines are downstream of the
  probe, so none of them can bound it.
- `SuiteRunner.run` runs one child and reports the verdict its exit code
  states. The log file keeps every byte; the terminal gets the noise-filtered
  view, optionally tagged so two parallel branches stay readable. Nothing
  parses output: a suite that prints "All tests passed!" and exits 1 failed.
- `RunLog` owns one run's output under
  `<app>/test_logs/<kind>/run_<timestamp>_<pid>/` — the pid is in the name so
  two runs starting in the same second cannot overwrite each other. `branch`
  gives a parallel branch its own summary file.
- `SuiteVerdict` says how a suite ended. `skipped` is a skip the caller asked
  for and keeps the run green; `notRun` is the environment refusing, and it
  reads as a skip in a summary table *and* as a failure in the exit code.
  `isSkipped` and `isFailure` are independent on purpose.
- `toolPath('flutter', appRoot)` resolves the app's pinned
  `.fvm/flutter_sdk/bin/flutter`, or the bare name when the app carries no
  link. Only SDK tools go through it; `xcrun`, `adb` and `gradlew` stay bare.
- `startDetached` is the one spawn that outlives the command: an emulator has
  to keep running after `carina` exits. It is its own seam
  (`proc/detached_process.dart`) rather than a flag on `ProcessStarter`,
  because a detached child is not signallable and must never land in
  `ProcessHost`'s live list, where `terminateAll` would kill the emulator a
  later run expects to find booted.
