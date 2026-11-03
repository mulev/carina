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
