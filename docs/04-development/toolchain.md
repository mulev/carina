# Toolchain

Carina builds against one Flutter version, and that version is written down
once. The file is `.fvmrc` at the repository root:

```json
{
  "flutter": "3.44.7"
}
```

That SDK ships Dart 3.12.2. Outside this page the version is only ever
written in code: `SupportedToolchain` in `packages/carina_cli`, the
`environment:` block of five pubspecs, `example/.fvmrc`, and the two fixture
trees under `packages/carina_cli/test/fixtures/`. Every one of them is locked
to this file by a test — `test/package/supported_toolchain_lock_test.dart` for
the constant, the pubspecs and `example/`, `carina_cli`'s own doctor suite
for the fixtures — and the bump procedure below walks the list.

## Getting the pinned SDK

[fvm](https://fvm.app) downloads and links SDKs per project. Install it once,
then run the bootstrap in a fresh clone:

```sh
dart pub global activate fvm   # or: brew tap leoafarias/fvm && brew install fvm
cd carina
fvm install                    # reads .fvmrc, links .fvm/flutter_sdk
```

After that, `fvm flutter` and `fvm dart` are the pinned SDK. Keep a
machine-wide Flutter if you want one; it is not the one this repo builds with.

## Dropping the `fvm` prefix

Typing `fvm` in front of every command gets old, and some tools call bare
`flutter` or `dart` on your behalf. `.envrc` solves that with
[direnv](https://direnv.net):

```sh
PATH_add .fvm/flutter_sdk/bin
```

Run `direnv allow` once after cloning. From then on, every shell that enters
the repo puts the pinned SDK first on `PATH`, and a bare `flutter --version`
reports what `.fvmrc` names.

This matters for `./validate`: its rows in `validators.conf` call bare
`flutter` and `dart`. Run it from a direnv-loaded shell, or as
`fvm exec ./validate run phase-exit`. A validator ledger produced against
whatever Flutter happened to be on `PATH` proves nothing about this repo.

## A generated app arrives already linked

`carina new` does the bootstrap above for you: it writes `.fvmrc` into the
new directory and runs `fvm install` there before the first Flutter command,
and the brick ships the same `.envrc` and `.gitignore` entries this repo
carries. So `cd <app> && ./validate run phase-exit` resolves the pin exactly
as it does here, with no `PATH` preparation and no bootstrap step of its own
— `direnv allow` is still worth running once, for the interactive shell.

On a machine with no `fvm`, generation prints one line naming the pin and the
command that fixes it, then continues on whatever Flutter is on `PATH`. The
app is complete either way; only the link is missing, and `fvm install` in
the generated directory makes it.

## What is tracked

| Path | Tracked | Why |
|---|---|---|
| `.fvmrc` | yes | the version declaration itself |
| `.envrc` | yes | five lines, identical on every machine |
| `.fvm/` | no | a symlink into your own fvm cache |
| `.direnv/` | no | direnv's local cache |
| `.vscode/` | no | this repo has always ignored the whole directory, so fvm's `settings.json` needs no entry of its own |

## The pin and the pubspecs are two different claims

`.fvmrc` says which SDK *this repository* builds with. The `environment:` block
in each pubspec says the floor a *consumer* has to meet:

```yaml
environment:
  sdk: ^3.12.0
  flutter: ">=3.44.7"
```

Five pubspecs carry both lines as literals: `packages/carina`,
`packages/carina_shots`, `packages/carina_firebase`, `packages/carina_iap` and
`example/`. `carina_cli` is pure Dart with no Flutter dependency, and the
workspace root `pubspec.yaml` is no package, so both declare `sdk` only. The
two fixture apps under `packages/carina_cli/test/fixtures/` carry both as well,
because they stand in for a synced consumer and the doctor suite runs against
them. The app template under `packages/carina_cli/.bricks/` carries neither as
a literal: it renders both from `SupportedToolchain`, so a generated app is
born on the supported pair.

The two claims move together. Raising the pin without raising the floors ships
a package that compiles here and fails for whoever takes it.

## Bumping the version

1. `fvm use <version>` — rewrites `.fvmrc` and relinks `.fvm/flutter_sdk`.
2. Raise `environment.sdk` and `environment.flutter` in the five pubspecs
   above, `environment.sdk` in the workspace root and `packages/carina_cli`,
   plus both fixture trees under `packages/carina_cli/test/fixtures/` —
   `sample_app` and `app_tree`, each of which carries a `pubspec.yaml` and an
   `.fvmrc` — and move `SupportedToolchain` in
   `packages/carina_cli/lib/src/toolchain/` to match. The app template and
   every app that runs `carina sync` follow that constant;
   `packages/carina/test/package/supported_toolchain_lock_test.dart` fails if
   it and `.fvmrc` disagree, and `carina_cli`'s doctor suite fails if a
   fixture does.
3. `cd packages/carina/example && carina sync` — `example/` consumes carina
   like any other app, so its `.fvmrc` is written from the constant rather
   than by hand.
4. Re-resolve: `flutter pub get` at the repo root resolves the workspace
   (`carina`, `carina_shots`, `carina_firebase`, `carina_iap`) and carina's
   example, and `cd packages/carina_cli && dart pub get` resolves the CLI.
   Relinking the SDK leaves every one of them pointing at the old one.
5. `(cd packages/carina && fvm flutter gen-l10n)`, then check that no
   translated string moved. The generator owns
   `lib/l10n/carina_localizations*.dart`; it never writes `.arb`.
6. `fvm dart format .` from the root. The formatter changes between SDKs more
   often than you would expect, and the `static` validator row fails on a diff.
7. Read https://docs.flutter.dev/release/breaking-changes for every stable
   release between the old version and the new one, and write down a verdict
   for each item — including the ones that do not apply, and why.
8. `./validate run phase-exit` with all six rows green.

Step 7 is the one people skip. The index is short, most items will not apply,
and the ten minutes it costs is the difference between a clean bump and a
mystery failure three weeks later.

## CI reads the same pin

Every `subosito/flutter-action@v2` step in `.github/workflows/` passes
`flutter-version-file: .fvmrc` and nothing else about the SDK, which is the
shape `carina sync` writes into a consumer — no `flutter-version:`, no
`channel:`, because either one is a second opinion about which SDK to
install. So a job installs the version this repo declares instead of whatever
stable happens to be newest that morning, and moving the pin stays one edit
to `.fvmrc`.

Each setup step is followed by `flutter --version`. That line is the only proof
in a job's log that the pin resolved. A version file the action cannot read is
a quiet fallback to the channel rather than an error, so the job goes green
either way.

`Check Formatting` and `Static Analysis` resolve the same five packages before
they run. `dart format` reads a file's language version from its package config
and falls back to the SDK's newest when there is none, so two jobs resolving
different sets would format one file by two different rules. That disagreement
is what the pin exists to end.

## Android

The example app under `example/` is the only Android build in this repo, and it
is what proves the pin works on Android at all.

You need JDK 17 (`example/android/app/build.gradle.kts` sets source, target and
JVM target to 17), an Android SDK, and — for the integration suite — a
connected phone or a booted emulator. The build is:

```sh
cd packages/carina/example && fvm flutter build apk --debug --flavor fixtures
```

The flavor is not optional. `example/pubspec.yaml` ships
`integration_test/fixtures/sample_plant.json` only under `fixtures`, and one
integration case asserts that asset is in the build, so a flavorless build
cannot run the suite.

`example/android/local.properties` is gitignored but load-bearing:
`settings.gradle.kts` reads `flutter.sdk` from it and feeds that path to
`includeBuild`, which decides which copy of the Flutter Gradle plugin compiles
the build. Point it at `.fvm/flutter_sdk` rather than at a version directory,
so a pin bump moves it by relinking the symlink. `fvm flutter build` rewrites
the line to the SDK it ran with, so check it after a build you ran another way.

### The pinned build dependencies

| Dependency | Version | Where it lives |
|---|---|---|
| Gradle | 8.14 | `example/android/gradle/wrapper/gradle-wrapper.properties` |
| Android Gradle Plugin | 8.11.1 | `example/android/settings.gradle.kts` |
| Kotlin Gradle Plugin | 2.2.20 | `example/android/settings.gradle.kts` |
| Java | 17 | `example/android/app/build.gradle.kts` |

All four sit exactly at the floor the pinned SDK recommends — the warn
thresholds in its `DependencyVersionChecker.kt` — so the build emits no
version complaint. AGP 8.11.x additionally wants Gradle 8.13 or newer, which
8.14 satisfies.

The SDK's *template* defaults are higher (Gradle 9.1.0, AGP 9.0.1, KGP 2.3.20),
but those are what `flutter create` writes into a new project, not a
requirement on an existing one. Adopting them crosses the AGP 8→9 boundary.
That is its own piece of work; do not fold it into an SDK bump.

### The two migrator flags

`example/android/gradle.properties` carries two flags that Flutter 3.44 wrote
itself, each under the comment the migrator emits:

```properties
android.builtInKotlin=false
android.newDsl=false
```

The first keeps the build on the standalone `org.jetbrains.kotlin.android`
plugin instead of AGP's built-in Kotlin support. The second keeps the legacy
AGP DSL instead of the AGP 9 one. Both are opt-outs the tool added to preserve
the build it found. Deleting them is not a cleanup — it changes the build
system, and either move deserves its own change with its own test run.

### SDK levels come from the SDK

`app/build.gradle.kts` hard-codes no API level. `compileSdk`, `minSdk`,
`targetSdk` and `ndkVersion` all read from the Flutter Gradle extension, which
on the pin means compileSdk 36, minSdk 24, targetSdk 36 and NDK 28.2.13676358.
A Flutter bump moves them by itself; writing a number here would mean chasing
it by hand forever.

### If you wire up Android CI

No workflow builds Android today. When one does, it has to create
`~/.android/debug.keystore` before any `--debug` build: a fresh runner has no
keystore and Gradle's `validateSigningDebug` task fails without one. fablum
already does this — see `fablum/docs/06-deployment/ci-cd.md` for the step
shape (PKCS12, alias `androiddebugkey`, `CN=Android Debug`, password
`android`), placed after the Java setup and before the build. Local machines
are unaffected because the keystore is already there.

### Running the suite

`example/` has its own `./validate` and its own `validators.conf`, and every
row runs carina's CLI from `packages/carina_cli` by path. The `phase-exit`
stage runs `carina check static` and the unit and native suites with
`--skip-integration`; `finalize` runs everything, device suites included.

```sh
cd packages/carina/example
dart run ../../carina_cli/bin/carina.dart --root . test all
dart run ../../carina_cli/bin/carina.dart --root . test integration --device <id>
```

The integration suite needs a device per declared platform. Carina resolves
one itself: a physical device beats a booted virtual one, a shut-down
simulator is booted rather than being a failure, and a declared platform with
no device at all is a failure rather than a skip. `carina devices` prints what
is attached and which one an unattended run would take, and `--device <id>`
overrides the choice. The flavor comes from `carina.yaml`'s `tests:` block,
not from the command line.

The run writes `example/test_logs/<kind>/run_<timestamp>_<pid>/`, one log per
suite or device plus `summary.log`.

## Apps built on carina get the pin from `carina sync`

An app that consumes carina does not maintain its own copy of any of this.
`carina sync` writes the supported toolchain into the app: `.fvmrc`, the
`environment:` block in its `pubspec.yaml`, and every `subosito/flutter-action`
step in `.github/workflows/`, which it points at `flutter-version-file: .fvmrc`
and strips of any `flutter-version:` or `channel:` it finds. `carina new`
generates an app that already carries all three, rendered from the same
constant. The key map is in [sync.md](sync.md).

So a bump reaches consumers in two steps: the procedure above, once, in this
repository — then `carina sync` in each app, which rewrites its pin from the
`SupportedToolchain` the new carina ships. Nothing is copied by hand, and
`carina doctor` reports an app that has fallen behind.

CI needs no third step. A workflow that reads `flutter-version-file: .fvmrc`
installs whatever the file holds, so the sync that moved the file moved CI with
it — the same arrangement [CI reads the same pin](#ci-reads-the-same-pin)
describes for this repository.
