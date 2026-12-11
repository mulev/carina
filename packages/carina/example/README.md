# Carina Garden

Reference app for the carina framework: a garden, not a bookshelf.

Built on [carina](https://github.com/mulev/carina), scaffolded with
`carina new`. Licensed under BSD-3-Clause — see [LICENSE](LICENSE).

## Running it

```sh
flutter pub get
flutter run --flavor prod
```

Both commands have to reach the Flutter version the repo pins, not whatever is
on your `PATH` — [the toolchain page](../../../docs/04-development/toolchain.md) says
which version that is and how to get it. iOS needs Xcode and CocoaPods on top of
that; the first build installs the pods itself.

## Build flavors

Two flavors, `prod` and `fixtures`, on both platforms. Same code, same identity,
same signing — the difference is what rides along. `pubspec.yaml` gates
`integration_test/fixtures/sample_plant.json` behind `fixtures`, so a `prod`
build has no way to carry test data.

```sh
flutter run --flavor prod                  # the app, as it ships
flutter build appbundle --flavor prod      # what `make android` runs
dart run ../../carina_cli/bin/carina.dart --root . test integration
```

The integration command names no flavor on the command line: `carina.yaml`'s
`tests:` block declares `fixtures`, and every device-bound suite builds with
it.

Declare a product flavor on Android and Gradle stops emitting a flavorless
variant, so every `flutter build`, `flutter run` and on-device `flutter test`
has to name one. iOS keeps its plain `Debug`/`Release`/`Profile` configurations
and the `Runner` scheme, so it would still build without a flavor. Name one
anyway and the same command works on both platforms.

Host `flutter test` takes no flavor. It runs on `flutter_tester`, which picks no
Gradle variant and no Xcode configuration, and needs none of the gated assets.

## iOS dependencies

Swift Package Manager, Flutter's default since 3.44, with CocoaPods installed
alongside it. One plugin forces that: `device_info_plus` 10.1.2 ships no
`Package.swift`, so the Podfile stays and installs exactly that pod. Every
other plugin resolves through the Swift package Flutter generates under
`ios/Flutter/ephemeral/`.

Nine build configurations, nine base xcconfigs. Each
`ios/Flutter/<Configuration>.xcconfig` includes its own
`Pods-Runner.<configuration>.xcconfig`, which is the file CocoaPods looks in —
a flavored configuration pointed at the unflavored one links the wrong pod set
the first time a flavor gets a pod of its own.

SwiftPM is a machine-level switch as well as a project one. If a build still
runs every plugin through CocoaPods, check `flutter config --list`:
`enable-swift-package-manager: false` there overrides the SDK default for every
project on that machine, and `flutter config --enable-swift-package-manager`
puts it back.

## Checking it

The repo validates itself. `validators.conf` says which command runs at which
stage, and `./validate` runs them and writes the result to `ledger`, which is
committed with the work it proves.

```sh
./validate run phase-exit     # format, analyze, the suites — before every commit
./validate verify phase-exit  # confirm the ledger matches the tree
./validate run finalize       # everything, once, before a release
```

`carina test all` is what the suites row calls; run it directly for the full
table. A suite that could not run — no device, no toolchain — fails; only a
skip you asked for passes.

## Where things live

| Path | What it is |
|---|---|
| `lib/main.dart` | The whole boot: identity, slots, the subsystems this app turned on |
| `lib/plant.dart` | The app's item — carina's seven-member contract plus your own fields |
| `lib/collection_screen.dart` | The first screen, over carina's collection grid |
| `lib/l10n/app_en.arb` | This app's strings. Carina's own are a separate set |
| `carina.yaml` | Identity, platforms, the subsystem list, and the `tests:`/`run:` blocks the runners read. Edit, then `carina sync` |
| `Makefile` | `make ios prod`, `make android prod`, `make build-number` |

## Changing the app's identity

`carina.yaml` is the single source of truth. Edit it, then:

```sh
carina sync       # writes the identity into every native project
carina generate   # refreshes lib/carina.g.dart
carina doctor     # reports anything still out of sync
```

## Artwork

A generated app ships none, so `carina.yaml`'s `icons:` and `splash:` blocks
are empty. Fill them in once you have the files — the keys are listed in
carina's `docs/04-development/new.md`.
