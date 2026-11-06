# Changelog

## 0.1.0

- First release. `carina generate` writes an app's `lib/carina.g.dart` from its
  `carina.yaml`, and `carina doctor` reports where the app's native projects,
  dependencies and wiring disagree with that file.
- `carina sync` writes the identity in `carina.yaml` into `pubspec.yaml` and
  the six native projects, then reports the leftovers it cannot fix: orphan
  IDE files, reverse-DNS tokens from a previous identity and Kotlin package
  directories that no longer match the application id. Running it twice
  changes nothing the second time; `--dry-run` exits 1 when a tree has
  drifted.
- `carina new` scaffolds a runnable app: `flutter create` for the platform
  projects, the `carina_app` brick over the top, then the identity sync and a
  resolved, formatted tree. The subsystems are chosen at generation time, so
  an app that did not ask for a paywall carries no import of one, and the
  generated repo validates itself from its first command.
- `carina shots` photographs the app for a store listing: it resolves one
  device per profile the app's `shots.json` declares, stages the fixtures,
  freezes the status bar at 9:41, drives the capture through `carina_shots`,
  copies the PNGs under the app version and fails on a shot the contract
  expected but the run did not produce. `carina new --integration-tests` now
  scaffolds the two entrypoints, a starter contract and the dev dependency
  the capture needs.
- The test rig an existing app can adopt. `carina.yaml` takes a `scripts:`
  key naming the facets carina owns: `runners`, `native` and `integration`.
  `carina sync` writes exactly those files from the templates `carina new`
  renders, leaves them executable, and adds the JUnit line the rendered
  Kotlin test needs to its Gradle module. `validators.conf` is never one of
  them — the runner is carina's, and the rows that decide when it runs are
  the repo's. `carina doctor` reports one warning per file that no longer
  matches, each with `fix: carina sync`. A second sync writes nothing. An
  app with no `scripts:` key keeps every script it already has, which is
  what makes the key an opt-in rather than a migration. The orchestrator
  those runners call understands `--skip-native`, `--native-only`,
  `--skip-android`, `--skip-ios`, `--android-device`, `--ios-device`,
  `--ios-class`, `--no-rerun`, `--clean` and `--parallel`.
- An app that declares the `integration` facet gets the product flavors its
  rig builds. `carina sync`'s Android writer declares `prod` and `fixtures`
  in the Gradle module, and the iOS writer adds the matching `Debug-`,
  `Release-` and `Profile-` build configurations, a shared scheme per flavor
  derived from the project's own `Runner.xcscheme`, and the flavored entries
  in the `Podfile`'s configuration map. Each is a one-time write: a module
  that already declares flavors is left alone, and the second sync writes
  nothing. Without them the rig's `--flavor fixtures` had no variant to
  resolve, so every generated app's integration suite failed on Android.
- `carina shots` names a flavor on the install and the drive when the target
  app declares product flavors, resolving `prod` from the app's own native
  projects and taking `--flavor` for an app that names its flavors
  differently.
- `carina shots` completes a capture on a tree nobody built: it builds the
  variant before installing it, with the same `--dart-define`s the drive
  uses, and hands the driver an absolute outputs directory. A failed drive
  now quotes the app's own output, not just stderr. The driver template it
  scaffolds imports `package:carina_shots/host.dart`, which compiles for the
  plain Dart VM the driver runs on.
- `carina doctor` reports toolchain drift. Carina states the Flutter version
  and Dart constraint it supports as data, and the doctor names every file in
  your app that disagrees: `.fvmrc`, the pubspec's `environment:` block — the
  missing `flutter` floor included, because sync writes one either way — and
  any `subosito/flutter-action` step pinning something else, reading its
  version from a file other than `.fvmrc`, or leaving a `flutter-version:`
  or `channel:` beside the `.fvmrc` it already reads. It writes nothing —
  every finding carries the edit that resolves it. `carina new` scaffolds
  the `.fvmrc` already pinned.
- `carina sync` writes the supported toolchain into the app. Three files:
  `.fvmrc` gets the pinned Flutter version, `pubspec.yaml`'s `environment:`
  block gets the Dart constraint and the Flutter floor, and every
  `subosito/flutter-action` step in `.github/workflows/` is normalized to
  `flutter-version-file: .fvmrc` — a `flutter-version:` or `channel:` beside
  it is removed, because a step naming a version is a copy that goes stale
  while a step naming the file cannot. `.fvmrc` keeps everything else it
  holds: the `flutter` key is replaced and `flavors`, `cachePath` and the
  rest of fvm's project config are written back as they arrived, and a file
  already naming the right version is left alone, formatting included.
  Comments and key order in the workflow and the pubspec survive, and a
  second run writes nothing. The doctor's toolchain findings now name
  `carina sync` as their fix, and the app template renders its pin from the
  constant instead of carrying a literal.
- A scaffolded app reads its own identity. The `carina_app` brick's
  `lib/main.dart` takes `appId`, `appName` and the shake channel from the
  `lib/carina.g.dart` that `carina new` emits, and signs outbound requests
  with `carinaUserAgent`, so `carina.yaml` is the only place a generated
  app's identity is written.
