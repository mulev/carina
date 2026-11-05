# `carina sync`

One command writes the identity in `carina.yaml` into every native project the
app ships:

```sh
cd my_app
carina sync
```

Carina ships no app identity. `carina.yaml` is where an app declares its own,
and sync copies those values into the files Xcode, Gradle, CMake and the web
runner read. It never invents a value, and it never leaves a donor's name
behind — the second half is what the stale scan at the end is for.

The command that proves the need: fablum was renamed from Epist across six
phases of hand edits covering Dart, Android, iOS, macOS, web, Windows and the
docs. `linux/runner/my_application.cc` still says `epist` on lines 48 and 52.
A human rename misses what nothing enumerates.

## What it writes

A key not in these tables is not sync's to write. The fablum values are what
the repo held when the key map was read.

### iOS

| File | Key | From |
|---|---|---|
| `ios/Runner/Info.plist` | `CFBundleDisplayName` | `app.display_name` |
| `ios/Runner/Info.plist` | `CFBundleName` | `app.name` |
| `ios/Runner.xcodeproj/project.pbxproj` | every `PRODUCT_BUNDLE_IDENTIFIER` | `app.bundle_id`, target suffix kept |
| `ios/Runner.xcodeproj/project.pbxproj` | every `INFOPLIST_KEY_CFBundleDisplayName` | `app.display_name` |
| `ios/Runner/<locale>.lproj/InfoPlist.strings` | `CFBundleDisplayName` | `app.display_names[locale]` |
| `ios/Runner.xcodeproj/project.pbxproj` | the `Debug-`, `Release-` and `Profile-` flavor configurations | `scripts: [integration]` |
| `ios/Runner.xcodeproj/xcshareddata/xcschemes/{prod,fixtures}.xcscheme` | the whole file | `scripts: [integration]`, derived from `Runner.xcscheme` |
| `ios/Podfile` | the flavored entries in the `project 'Runner'` map | `scripts: [integration]` |

fablum ships 49 `.lproj` directories, each holding an empty
`InfoPlist.strings`. They exist so iOS registers the locale. That empty file is
the only home `app.display_names` has, so sync writes the ones that exist and
reports a declared locale whose directory does not — creating an `.lproj`
registers a locale with iOS, which is the app author's decision.

### Android

| File | Key | From |
|---|---|---|
| `android/app/src/main/AndroidManifest.xml` | `android:label` | `app.display_name` |
| `android/app/build.gradle.kts` | `namespace` | `app.application_id` |
| `android/app/build.gradle.kts` | `applicationId` | `app.application_id` |
| `android/app/build.gradle.kts` | `flavorDimensions` and the `prod`/`fixtures` `productFlavors` | `scripts: [integration]` |

`manifestPlaceholders["applicationName"]` is left byte for byte as it was. It
names an app-owned class — fablum points it at `FablumCarApplication`, its
Android Auto host — and carina ships no business rule. The stale scan reports
it after a rename instead.

Localized Android labels are out of scope: neither donor app has a
`res/values-<locale>/strings.xml`, so `app.display_names` reaches iOS only.

### Product flavors, for the integration rig

An app that declares `scripts: [integration]` runs its integration suite with
`--flavor fixtures`, because `pubspec.yaml` gates the fixture assets on that
flavor. The flavor has to exist, so sync declares the pair — `prod` and
`fixtures`, identical in every other respect — in `android/app/build.gradle.kts`
and in the Xcode project.

It is a one-time write per app, not a value sync keeps current: a module that
already declares `productFlavors`, or a project that already has the
configurations, is left alone. The plain `Debug`, `Release` and `Profile`
configurations stay beside the flavored ones, so `Runner.xcscheme` and a
flavorless iOS build keep working — Gradle is the platform with no flavorless
variant, not Xcode.

The `Podfile` is the one file sync cannot create here: Flutter writes it on
the first iOS build, and a configuration missing from its `project 'Runner'`
map gets no Pods settings at all. Sync extends the map when the file exists,
so an app generated before its first build is correct after the build and the
next `carina sync`.

### macOS

| File | Key | From |
|---|---|---|
| `macos/Runner/Configs/AppInfo.xcconfig` | `PRODUCT_NAME` | `app.display_name` |
| `macos/Runner/Configs/AppInfo.xcconfig` | `PRODUCT_BUNDLE_IDENTIFIER` | `app.bundle_id` |
| `macos/Runner/Configs/AppInfo.xcconfig` | `PRODUCT_COPYRIGHT` | `app.organization`, year kept |
| `macos/Runner.xcodeproj/project.pbxproj` | `PRODUCT_BUNDLE_IDENTIFIER` | `app.bundle_id`, suffix kept |

`macos/Runner/Info.plist` needs no write at all. All 31 of its lines resolve
through `$(PRODUCT_NAME)`, `$(PRODUCT_BUNDLE_IDENTIFIER)` and
`$(PRODUCT_COPYRIGHT)`, `NSHumanReadableCopyright` included, so the
`AppInfo.xcconfig` write covers them. The `com.example` sitting in
`PRODUCT_COPYRIGHT` is a `flutter create` default fablum never replaced, and
it is the first thing sync fixes.

### Windows

| File | Key | From |
|---|---|---|
| `windows/CMakeLists.txt` | `project(<name> LANGUAGES CXX)` | `app.name` |
| `windows/CMakeLists.txt` | `set(BINARY_NAME …)` | `app.name` |
| `windows/runner/Runner.rc` | `CompanyName` | `app.organization` |
| `windows/runner/Runner.rc` | `FileDescription` | `app.display_name` |
| `windows/runner/Runner.rc` | `InternalName` | `app.name` |
| `windows/runner/Runner.rc` | `LegalCopyright` | `app.organization`, year kept |
| `windows/runner/Runner.rc` | `OriginalFilename` | `app.name` + `.exe` |
| `windows/runner/Runner.rc` | `ProductName` | `app.display_name` |
| `windows/runner/main.cpp` | the `window.Create(L"…")` title | `app.display_name` |

### Linux

| File | Key | From |
|---|---|---|
| `linux/CMakeLists.txt` | `set(BINARY_NAME …)` | `app.name` |
| `linux/CMakeLists.txt` | `set(APPLICATION_ID …)` | `app.application_id` |
| `linux/runner/my_application.cc` | `gtk_header_bar_set_title` | `app.display_name` |
| `linux/runner/my_application.cc` | `gtk_window_set_title` | `app.display_name` |

### Web

| File | Key | From |
|---|---|---|
| `web/index.html` | `<title>` | `app.display_name` |
| `web/index.html` | `apple-mobile-web-app-title` | `app.display_name` |
| `web/index.html` | `description` | `app.description` |
| `web/manifest.json` | `name`, `short_name` | `app.display_name` |
| `web/manifest.json` | `description` | `app.description` |

Values written into `index.html` are HTML-escaped, so a description carrying an
`&` lands as `&amp;`.

### pubspec

| File | Key | From |
|---|---|---|
| `pubspec.yaml` | `name` | `app.name` |
| `pubspec.yaml` | `description` | `app.description` |
| `pubspec.yaml` | `version` | `app.version` |
| `pubspec.yaml` | `flutter_launcher_icons:` | the `icons:` block, whole |
| `pubspec.yaml` | `flutter_native_splash:` | the `splash:` block, whole |

`pubspec.yaml` is not a platform, so it is never gated on `platforms:` and
never skipped. An app that declares no platforms at all still needs its name
and description synced. The two blocks are projected whole and appear even
when the pubspec has none; `package:yaml_edit` makes the edit surgically, so
comments and key order survive.

`app.channel_prefix`, `app.user_agent`, `app.support_email` and `app.homepage`
have no native-project home. The generated config carries them — see
[cli.md](cli.md).

### Toolchain

| File | Key | From |
|---|---|---|
| `.fvmrc` | `flutter` | `SupportedToolchain` |
| `pubspec.yaml` | `environment.sdk` | `SupportedToolchain` |
| `pubspec.yaml` | `environment.flutter` | `SupportedToolchain` |
| `.github/workflows/*.yml` | `jobs.*.steps[*].with.flutter-version-file` | the constant `.fvmrc` |

The toolchain is not a platform either, and not a `carina.yaml` key: the
supported Flutter version is carina's statement about itself, so there is
nothing for an app to declare and nothing to gate on. Sync writes `.fvmrc`
into an app that has none and corrects one that names another version. It
corrects the `flutter` key alone: `.fvmrc` is fvm's project config, so
`flavors`, `cachePath` and anything else `fvm use` put there is decoded and
written back untouched. A file whose pin is already right is left as it is,
formatting included, so carina and `fvm use` never revert each other.

In a workflow, sync normalizes the shape of a `subosito/flutter-action` step
and never the version: `flutter-version:` and `channel:` are removed where it
finds them, and the step is pointed at `flutter-version-file: .fvmrc`. A step
that names a version is a second copy of the pin that goes stale the next time
`.fvmrc` moves, and nothing fails when it does — CI installs the older SDK and
goes green. A step that names the file cannot drift. Sync rewrites the inputs
of a step the workflow already has and never adds one; which steps a job runs
is the repo's decision.

`carina doctor` reads the same three places and reports what disagrees — see
[cli.md](cli.md). Every finding it raises names `carina sync` as the fix,
because this is the writer that performs it.

### Test rig

| File | Facet | From |
|---|---|---|
| `validate` | `runners` | the carina_app brick, verbatim |
| `scripts/run_all_tests.sh` | `runners` | the brick, rendered from `app.display_name` and `scripts:` |
| `scripts/selftest_all_tests_runner.sh` | `runners` | the brick, rendered from `scripts:` |
| `scripts/build_number.sh` | `runners` | the brick, verbatim |
| `ios/RunnerTests/RunnerTests.swift` | `native`, with `ios` in `platforms:` | the brick, verbatim |
| `android/app/src/test/kotlin/<application id>/MainActivityTest.kt` | `native`, with `android` in `platforms:` | the brick, rendered from `app.application_id` |
| `scripts/run_native_unit_tests.sh` | `native` | the brick, rendered from `app.display_name` and `platforms:` |
| `scripts/selftest_native_runner.sh` | `native` | the brick, rendered from `platforms:` |
| `scripts/run_integration_tests.sh` | `integration` | the brick, rendered from `app.display_name` |
| `scripts/selftest_integration_runner.sh` | `integration` | the brick, verbatim |

The key is opt-in. A `carina.yaml` with no `scripts:` key owns none of these
files and sync writes none of them, which is why an existing app adopts the
rig by declaring a facet rather than by running a migration.

A facet writes only what `platforms:` allows. `native` on an iOS-only app
writes the XCTest case and no Kotlin test, and the runner it writes drives the
platforms it found.

Declaring `native` also puts one line in `android/app/build.gradle.kts` — the
JUnit test dependency the rendered Kotlin test compiles against. The Android
target writes it, alongside the namespace and applicationId, because two
writers editing one file would each compute their change from the bytes before
the other landed. That file is the app's own, with its namespace, applicationId
and signing config, so sync adds the line to the `dependencies` block that is
there rather than rendering a replacement. A module that already names a
`junit:junit` coordinate is left alone, whichever version it pinned, which is
why the second sync writes nothing here either.

The written files are left executable. A mason bundle carries no file mode, so
the bit is restored after the bytes land — an app whose `./validate` is not
runnable fails at its first command.

`validators.conf` is never written into an existing app. The runner is placed
and never edited, but which rows run at which stage is the repo's own
decision, and overwriting it would take that decision away. `carina new` still
renders it once, into a repo that has none.

## Run it twice, nothing happens

Run 1 changes the tree. Run 2 performs zero writes and leaves every
modification time alone. That is not a check bolted on afterwards; it falls
out of how the rewrites work.

Sync replaces the value span inside an assignment it found. It never replaces
a token across a file. A `replaceAll('fablum', 'komiro')` would also rewrite
`FablumIntents`, the Kotlin package path and the word in a comment, and it
would do something different on the second run than on the first. An anchored
span substitution is a fixed point by construction: feed it a value the file
already holds and nothing matches, so nothing is rewritten.

Each writer returns the bytes it would put in a file and writes nothing
itself. One place compares before and after, and only a file whose bytes
actually differ is opened. That is also why `--dry-run` costs nothing.

Two files get a parse instead of a span edit, each for a reason:

- `web/manifest.json`, because JSON has no comments to lose. The writer
  reproduces the indent and the final byte the file already uses rather than
  assuming Flutter's template — fablum's manifest is four-space indented and
  ends on its closing brace, with no trailing newline.
- `pubspec.yaml`, through `yaml_edit`, because `icons:` and `splash:` are whole
  blocks that must appear even when the pubspec has none.

`Info.plist` deliberately does not get one. Round-tripping through an XML
parser renormalizes attribute quoting and self-closing tags across all 234
lines of fablum's file, which breaks byte-identity on the 232 lines sync has
no business touching.

## Xcode target suffixes

fablum's iOS project carries 27 `PRODUCT_BUNDLE_IDENTIFIER` assignments: nine
bare, nine ending `.FablumIntents`, nine ending `.RunnerTests`. Sync reads the
prefix those assignments share off the project file, not off config, so it is
correct on a project nobody has synced before — which is every project, once.
A target suffix is then preserved on the new prefix.

Renaming a target means renaming its group, its directory and its
`INFOPLIST_FILE` path with it. That is a project-structure change, not
identity propagation, so sync leaves it and the scan reports it.

## Stale artifacts

After the writers finish, sync walks the post-write tree and reports what it
could not fix. It prints the path and the fix, exits 0 regardless, and deletes
nothing. An `.iml` may be open in someone's IDE, and an orphan package
directory holds real source whose `package` declaration has to move with it.
There is no `--prune` flag. `carina doctor` runs the same scan and prints the
same artifacts as warnings; it scans before sync's writers rather than after
them, so it may also name leftovers sync fixes itself
(`docs/04-development/cli.md`, *Stale identity checks*).

Three detectors:

**Orphan files.** A basename that embeds a project identifier which is not
`app.name`, matched against what Flutter and the JetBrains IDEs generate:
`<id>.iml`, `<id>_android.iml`, `<id>.storekit`, `<id>.xcscheme`. komiro was
forked from fablum and still carries `fablum.iml` at its repo root and
`android/fablum_android.iml`. `Runner` is the Flutter template's own target
name and is never treated as an app id.

A scheme named for a flavor the project itself declares is not a leftover.
Flutter builds an iOS flavor from build configurations called
`Debug-<flavor>`, `Release-<flavor>` and `Profile-<flavor>`, and names the
scheme that selects them `<flavor>.xcscheme` — so fablum's `prod.xcscheme` and
`fixtures.xcscheme` are its own flavors, not a previous app's files. The scan
reads the flavor names out of the `project.pbxproj` of `ios/` and `macos/`,
which is the same project the scheme belongs to.

**Leftover tokens.** A reverse-DNS identifier that shares the organization
prefix of `app.application_id` but is neither it nor an extension of it, or a
name listed in `app.previous_names`. Read in every file sync owns, plus
`.github/workflows/*.yml` — fablum's `test.yml` still uploads coverage under
`flags: epist`.

A reverse-DNS leftover has a shape the scan recognises unaided. A bare word
does not, which is why `previous_names` exists: `epist` is just a word, and
fablum was still carrying it four phases after the rename.

On a renamed tree this also catches the macOS project, which references
`fablum.app` as its built product and in three `TEST_HOST` paths. The product
file name is derived from `PRODUCT_NAME`, and fablum's own project disagrees
with its own setting already — it builds `Fablum.app` and references
`fablum.app`. Guessing the casing is not sync's call, so it reports instead.

**Orphan source directories.** `android/app/src/{main,test}/kotlin/<path>`
where `<path>` is not `app.application_id` with dots replaced by slashes. A
directory holding Kotlin sources in no package at all — the sources sit
directly in `.../kotlin` — is reported as holding no package.

That is the state of every app generated before carina rendered its Android
unit test into the application id's package. `carina sync` writes the packaged
`android/app/src/test/kotlin/<application id as a path>/MainActivityTest.kt`
and leaves the flat `android/app/src/test/kotlin/MainActivityTest.kt` where it
is; the scan then reports the flat one. Delete it by hand. Sync does not,
because deleting would need a delete `SyncChange` kind and its dry-run
rendering for one migration, and because a source file is not sync's to
remove.

## Flags and exit codes

`--root` comes from the runner and defaults to the current directory. The
command adds two flags and no third.

`--dry-run` reports what would change and writes nothing. `--no-stale-check`
skips the scan on a tree whose leftovers are known and accepted.

| Exit code | Meaning |
|---|---|
| 0 | synced, or already clean — stale artifacts never change this |
| 1 | `--dry-run` found a change, or a declared platform is missing on disk |
| 2 | `carina.yaml` is missing or does not parse |

In CI, `carina sync --dry-run` fails the job when the native projects have
drifted from `carina.yaml`:

```yaml
- run: dart pub global activate carina_cli
- run: carina sync --dry-run
```

## Platforms

A platform in `platforms:` whose directory is missing fails the run, naming
the directory. The config is lying about the app, and a silent pass would hide
it. A platform on disk that `platforms:` does not declare is skipped and named
in the report.

`carina doctor` reads the same key set and reports what sync writes, so the two
commands cannot contradict each other. The doctor's fix line is this command.
