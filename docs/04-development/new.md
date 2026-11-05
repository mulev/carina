# `carina new`

Scaffolds a runnable carina app: the platform projects Flutter owns, an app
that boots, and the repo tooling that checks it. The subsystems are chosen at
generation time, so an app that never asked for a paywall has no import of one.

```sh
dart pub global activate carina_cli
carina new reading_room --org dev.example --store --viewer --integration-tests
cd reading_room
./validate run phase-exit
flutter run
```

The second command is the point: a freshly generated app passes its own
checks. Nothing is left as an exercise.

## What it does, in four steps

1. **The pin is materialized.** `carina new` writes `.fvmrc` into the target
   directory and runs `fvm install --skip-pub-get` there, which links
   `.fvm/flutter_sdk` to the Flutter version that file names. Every Flutter
   and Dart command below then runs out of that link rather than out of
   whatever SDK the generating shell happened to resolve — the app is built
   with the version it declares, from its first command. A machine with no
   `fvm`, or an install that fails, prints one line naming the pin and
   carries on with the ambient SDK; generation does not depend on fvm.
2. **`flutter create`** writes the platform folders — Xcode project, Gradle
   build, web shell. Flutter owns those and keeps them current, so carina asks
   for them rather than shipping copies that age.
3. **The `carina_app` brick renders over the top**, replacing `lib/`,
   `pubspec.yaml` and `test/` with the app this framework expects, and adding
   the repo scaffolding below. It re-renders `.fvmrc` with identical bytes.
   The placeholder widget test `flutter create` leaves behind tests the
   counter app it wrote, so it is removed.
4. **The toolchain pass** restores the executable bit the bundle cannot carry,
   resolves the dependencies, writes `carina.yaml`'s identity into every
   native project and formats the tree. The dependency step comes first
   because `flutter pub get` is what writes `ios/Podfile`, and the identity
   pass is what maps the app's flavors into it — reversed, a generated app
   shipped a Podfile no flavor had been written into. The format step is not
   cosmetic either: the generated app's first validator row is a format check.

## Options

| Option | Default | What it decides |
|---|---|---|
| `<app_name>` | — (required) | The Dart package name, and the directory the app lands in |
| `--org` | `com.example` | Reverse-DNS prefix handed to `flutter create --org` |
| `--display-name` | title-cased app name | What a user sees |
| `--description` | `A carina app.` | `pubspec.yaml` and `carina.yaml` |
| `--support-email` | `support@example.com` | `carina.yaml` — required to be non-empty, so it has a placeholder |
| `--repository` | none | `pubspec.yaml: repository`, and the homepage in `carina.yaml` |
| `--platforms` | `ios,android` | Any of `ios,android,macos,windows,linux,web` |
| `--item` | `item` | The app's item noun — carina ships none |
| `--item-plural` | noun + `s` | The plural, for empty states and copy |
| `--licence` | `BSD-3-Clause` | `BSD-3-Clause` or `MIT`; writes the body into `LICENSE` |
| `--carina-path` | none | Depend on a carina checkout instead of pub.dev |
| `--monetization` | off | Purchase plumbing and the paywall |
| `--guidance` | off | The teaching engine and a one-lesson catalog |
| `--guidance-renderer` | `inline-note` | `inline-note` or `spotlight` |
| `--catalog` | off | A remote-catalog screen over the OPDS dialect |
| `--viewer` | off | The chrome around one open item |
| `--store` | off | Persist the collection in carina's sqflite item store |
| `--debug-overlay` | off | Carina's debug overlay, in debug builds |
| `--all` | off | Every subsystem above |
| `--integration-tests` | off | The integration rig and its fixture flavor |

`--all` leaves `--integration-tests` off on purpose: the rig costs a
device-bound suite, which is a separate decision from compiling a facet in.

`--guidance-renderer spotlight` without `--guidance` is rejected rather than
ignored — a renderer for a subsystem that is off is a typo, not a preference.

## What each subsystem costs

| Flag | Files added | Wiring |
|---|---|---|
| `--monetization` | none | `carina_iap` in `dependencies:`, two imports, one `Monetization` value holding an `InAppPurchaseStore`, one `services:` entry in `main.dart` |
| `--guidance` | `lib/guidance_lessons.dart` | the `guidanceOverlay` slot, and a `GlobalKey` on the grid's first cell for a lesson to point at |
| `--catalog` | `lib/catalog_screen.dart` | an app-bar action on the collection |
| `--viewer` | `lib/viewer_screen.dart` | what opening an item does |
| `--store` | `lib/<item>_store.dart` | one `services:` entry; the screen reads and writes through the store |
| `--debug-overlay` | none | one `debugActions:` line |
| `--integration-tests` | `integration_test/**`, two scripts | a `suites` row that skips them, a `fixtures` asset flavor, the `prod`/`fixtures` product flavors in both native projects |

Leaving a subsystem off writes no import of it, which is the measurement that
matters: a facet an app never names is never linked into its binary.

### The flavors the integration rig brings

The rig runs its suite with `--flavor fixtures`, because `pubspec.yaml` gates
`integration_test/fixtures/` on that flavor. So `carina new
--integration-tests` declares the pair every build then names: `prod` and
`fixtures` in `android/app/build.gradle.kts`, the matching `Debug-`,
`Release-` and `Profile-` build configurations in the Xcode project, and a
shared `prod.xcscheme` and `fixtures.xcscheme` beside `Runner.xcscheme`. The
generated `Makefile` and the native runner name `prod`; the integration
runner names `fixtures`.

They are written by the same writers `carina sync` runs, so an existing app
that adds the facet gets them from `carina sync` rather than by hand. Gradle
is the reason the pair is two rather than one: it emits no flavorless variant
once a single flavor exists, so a store build needs a name for "without the
test fixtures".

## The generated tree

```
.envrc                  PATH_add .fvm/flutter_sdk/bin, for direnv
.fvmrc                  the Flutter version, linked at .fvm/flutter_sdk
.gitignore              ledger is deliberately NOT ignored; .fvm/ and .direnv/ are
CHANGELOG.md
LICENSE                 the body your --licence chose
Makefile                make ios|android dev|prod, build-number, install-hooks
README.md
analysis_options.yaml   package:flutter_lints/flutter.yaml
carina.yaml             identity, platforms, the script facets, the subsystem list
carina_l10n.yaml        the review prose and the iOS lproj seed
l10n.yaml               gen-l10n, output beside the ARBs
pubspec.yaml
validate                the generic runner, byte-identical to carina's own
validators.conf         static + suites (phase-exit), all (finalize)
android/app/src/test/kotlin/<application id>/MainActivityTest.kt   JVM unit test; `:app:testDebugUnitTest` runs it
ios/RunnerTests/RunnerTests.swift   XCTest case, replacing flutter's placeholder
lib/main.dart           the whole boot
lib/<item>.dart         your item: carina's seven members plus your fields
lib/collection_screen.dart
lib/l10n/app_en.arb     this app's strings; carina's are a separate set
scripts/build_number.sh
scripts/run_all_tests.sh
scripts/run_native_unit_tests.sh   Kotlin + XCTest suites; only with a native platform
scripts/selftest_all_tests_runner.sh  proves the orchestrator parses the flags validators.conf passes
scripts/selftest_native_runner.sh  proves that runner fails when it cannot run
test/app_config_test.dart    builds appConfig, so a boot that throws fails here
test/collection_screen_test.dart
```

Plus, per subsystem, the files in the table above.

## The brick's variables

`carina new` resolves every value before rendering; nothing is prompted for.
Mustache has no string comparison and no list-membership test, so each choice
also arrives as a derived boolean — `platform_ios`, `guidance_spotlight`,
`has_services`, `has_repository`, and `native_tests`, which is true when the
app declares `ios` or `android`.

| Group | Variables |
|---|---|
| Identity | `app_name`, `display_name`, `description`, `org`, `organization`, `bundle_id`, `application_id`, `application_id_path`, `channel_prefix`, `user_agent`, `support_email`, `homepage`, `repository`, `has_repository` |
| Vocabulary | `item_label`, `item_noun`, `item_noun_plural` |
| Licensing | `licence`, `licence_mit`, `copyright_holder`, `copyright_year` |
| Dependency | `carina_dependency`, `carina_shots_dependency`, `carina_iap_dependency`, `carina_override` |
| Platforms | `platform_ios`, `platform_android`, `platform_macos`, `platform_windows`, `platform_linux`, `platform_web`, `native_tests` |
| Subsystems | `monetization`, `guidance`, `guidance_spotlight`, `catalog`, `viewer`, `store`, `debug_overlay`, `has_services`, `integration_tests` |

The brick lives at `carina_cli/.bricks/carina_app/` and is carried in the
binary as `lib/src/new/carina_app_bundle.dart`. Edit a template, then:

```sh
cd carina_cli
dart run tool/bundle_brick.dart
```

`test/new/bundle_freshness_test.dart` fails when that step is skipped, so a
stale bundle cannot ship. The brick directory is hidden — a leading dot —
because `dart format` has no exclude list and cannot parse a `.dart` file with
mustache in a class name: it exits 65 and takes the repo's `static` validator
row with it. `dart format` skips dotted directories; the analyzer does too.

## What the repo tooling gives you

`validators.conf` is the generated repo's own:

```
phase-exit | static | dart format --output=none --set-exit-if-changed . && flutter analyze
phase-exit | suites | ./scripts/run_all_tests.sh --no-rerun
finalize   | all    | ./scripts/run_all_tests.sh --parallel
```

With `--integration-tests`, the `suites` row gains `--skip-integration`: that
suite needs a device, and a row that cannot run is a failed row, never a quiet
pass. `scripts/run_integration_tests.sh` holds that rule — no device means
exit 1 and a message naming the flag that skips it on purpose — and
`scripts/selftest_integration_runner.sh` proves the rule still holds, with a
stubbed `flutter`, no device and no network.

`--no-rerun` reuses Android's Gradle build cache for the per-phase runs, while
`finalize` keeps the runner's clean-rebuild default and runs the two native
platforms concurrently with `--parallel`. Without a native platform both flags
are no-ops, and they are still rendered: the row keeps working when a platform
is added later. `scripts/selftest_all_tests_runner.sh` runs every row of this
repo's own `validators.conf` against stubbed delegates, so a flag the config
passes and the runner does not parse fails there rather than mid-stage.

The orchestrator parses every flag in every generated app and hands each one to
the delegate that implements it:

| Flag | Who implements it |
|---|---|
| `--skip-unit`, `--unit-only` | the orchestrator — the unit row is `flutter test` |
| `--skip-native`, `--native-only` | the orchestrator; the row itself is `scripts/run_native_unit_tests.sh` |
| `--skip-integration`, `--integration-only` | the orchestrator; the row is `scripts/run_integration_tests.sh` |
| `--skip-android`, `--skip-ios`, `--ios-class <Class>` | forwarded to the native runner |
| `--ios-device <udid>` | forwarded to the native runner, and names the integration device when no `--android-device` was given |
| `--android-device <id>` | forwarded to the integration runner as its single `--device` |
| `--no-rerun` | inverts the default: without it the native runner gets `--rerun`, a clean Gradle rebuild |
| `--parallel` | forks the Android and iOS native branches; one device means one integration run, so nothing else forks |
| `--clean` | deletes `test_logs/` before the run |
| `--fail-fast` | stops after the first failing suite |
| `--verbose` | forwarded to both delegates |
| `--help`, `-h` | print the option list |

A delegate script that is missing or not executable is a FAIL row naming it,
not a shorter table.

An app with a native platform also gets `scripts/run_native_unit_tests.sh`,
which runs the Android Kotlin suite through `:app:testDebugUnitTest` and the
iOS suite through `xcodebuild test -only-testing:RunnerTests`, building for
the simulator first because XCTest otherwise tests a stale bundle. The same
rule holds: no JDK, no simulator and no Gradle wrapper each exit non-zero
naming the flag that skips that suite on purpose, and
`scripts/selftest_native_runner.sh` proves it with `gradlew`, `xcodebuild`
and `xcrun` stubbed out.

| Flag | What it does |
|---|---|
| `--skip-android` | leave the Gradle suite out on purpose — exits 0 |
| `--skip-ios` | leave the XCTest suite out on purpose — exits 0 |
| `--rerun` | `clean` plus `--rerun-tasks`, so Gradle recompiles instead of reporting UP-TO-DATE |
| `--java-home <path>` | use this JDK; a path that is not a JDK 17+ fails the run rather than falling back |
| `--ios-device <udid>` | test on this simulator instead of the first booted one |
| `--ios-class <Class>` | narrow to `-only-testing:RunnerTests/<Class>` |
| `--verbose` | stream full tool output instead of the signal lines |
| `--help`, `-h` | print the option list |

`ledger` is written by `./validate run` and committed with the work it proves,
which is why the generated `.gitignore` leaves it alone.

## What `carina new` does not do

- **No icons and no splash artwork.** A generated app has none, so
  `carina.yaml`'s `icons:` and `splash:` blocks are rendered empty. Fill them
  in once you have the files; the key map is in [cli.md](cli.md).
- **No store assets.** Screenshots, listings and the capture rig are their own
  tooling.
- **No CI workflow.** The checks are in `validators.conf`; wiring them to a CI
  provider is one `./validate run finalize` step, and which provider is yours.

`carina generate` used to be on that list, and it was wrong there: the app it
produced failed its own `carina doctor` on the first check, which is broken
output rather than a step left to the reader. `new` writes `lib/carina.g.dart`
itself, before the formatter runs over it. You run `carina generate` again when
you edit `carina.yaml`.

## Identity, and why `new` syncs it

`flutter create --org com.example` derives an iOS identifier by camel-casing
the project name: `demo_app` becomes `com.example.demoApp`. `carina.yaml`'s
schema requires lowercase reverse-DNS, and an identifier with an underscore is
one Apple rejects — so `carina new` records `com.example.demoapp` and then runs
the same identity sync `carina sync` does, which writes it into every native
project. A generated app is therefore in sync on day one, whatever its name.

Change the identity later by editing `carina.yaml` and running `carina sync`.
See [sync.md](sync.md).

## Working on the brick

```sh
cd carina_cli
dart test test/new          # the brick's contract, in milliseconds
dart test test/integration  # two real apps, generated and validated
```

The integration suite generates into a temp directory, commits the tree —
`./validate` stamps the commit it ran at — and runs the generated app's own
`./validate run phase-exit`. One scenario is the plain scaffold; the other
turns on every subsystem at once, which is what proves the opt-in blocks
compile together rather than only one at a time.
