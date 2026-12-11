# Integration tests

`carina test integration` runs an app's device-bound suite on every device
this invocation resolved. It is the port of fablum's
`scripts/run_integration_tests.sh`, with one behaviour changed on purpose: the
script ran one device per platform, and this command runs a matrix.

```
$ carina test integration --all-devices --parallel
[android] ▶  Android — Pixel 8 — integration_test/all_tests.dart
[ios]     ▶  iOS — iPhone 16 Pro — integration_test/all_tests.dart
✔ Android — Pixel 8 — integration_test/all_tests.dart passed in 4m 12s
✔ iOS — iPhone 16 Pro — integration_test/all_tests.dart passed in 5m 08s
All requested suites ran and passed.
Logs: /app/test_logs/integration/run_20261107_094112_84213/
```

## Two phases, per device

Every device runs the same two phases, in this order.

**Phase 1 — `flutter test <integration_entrypoint>`.** The whole entrypoint in
one build and one install. `--no-test-assets` is on this argv and is not an
optimisation: on a device the suite reads its assets from the installed app
bundle, so the host-side copy in `build/unit_test_assets` is dead weight — and
it is a shared path every parallel branch writes at once, which crashed the
tool with `impellerc failure: Could not write file to
build/unit_test_assets/shaders/stretch_effect.frag`.

**Phase 2 — `flutter drive`, once per [`tests.device_only`](../04-development/cli.md#tests)
entry.** The files that need native gestures or hardware a `flutter test` run
on a device cannot reach. Each is driven through `integration_test_driver.dart`
at the app root with `--dart-define=CARINA_DEVICE_TESTS=true`, so a test can
tell it is on a real device. An app that lists `device_only` entries without
that driver file is a configuration error, reported as exit 2 before anything
is built.

Both phases run with `--no-pub`. Dependencies are resolved exactly once per
invocation, before any device work, by the same route every carina suite
uses — a tracked `pubspec.lock` is resolved strictly against itself and an
untracked one is not resolved at all. Two concurrent `flutter pub get` runs in
one directory race on `.dart_tool/package_config.json`, which is why the call
sits ahead of the dispatch and never inside a branch.

## The device matrix

Carina's own example script picked one device with `head -1`, so attaching a
phone silently moved the suite's coverage off iOS and nothing reported it.
That is the defect this command closes.

Devices come from one `flutter devices --machine --device-connection=attached`
scan, filtered to the platforms `carina.yaml` declares and ordered
**physical → running virtual → stopped virtual**. With no flags, one device per
declared platform is taken, and the ordering means an unattended run takes the
phone rather than whichever simulator happened to be awake. `--all-devices`
takes every attached device of a declared platform; `--device` names them
outright, repeatably, in the order you name them.

A virtual target that is not running is started **before any build**: a
shut-down simulator goes through `simctl bootstatus`, a stopped emulator
through the AVD start. Booting after the build is the bug itself — measured
2026-11-04, a 519-second Xcode build followed by CoreSimulator code 405,
`Unable to lookup in current state: Shutdown`. A target already running is
left alone, so nothing is cold-booted twice.

## A skip you asked for, and one you did not

| Outcome | When | Exit code |
|---|---|---|
| `‣ iOS — skipped (explicitly skipped)` | `--skip-ios` / `--skip-android` | leaves it at 0 |
| `NOT RUN — no device found. …` | a declared platform with no device, a simulator that would not boot, a `--device` id that is not attached | **1** |

A platform the app does not declare produces neither: it was never asked for.
Everything else that was asked for and did not run fails the run and says what
makes the next one work. No suite can report success without having run.

## App state is wiped before each device

Before the first phase on a device, the app's on-device state is cleared:
`adb shell pm clear <application_id>` on Android, `xcrun simctl uninstall
<udid> <bundle_id>` on an iOS simulator. The two ids are read separately
because they differ in practice — `carina.yaml` carries both.

Without it, `flutter test` reinstalls the app but does not clear its data, so a
second run on a warm device inherits the previous run's persisted state and its
`code_cache` fixture debris. The resumed background work then contends with the
early test files for the shared database, the network and the rate limiter,
inflating run time several-fold until the backlog drains.

After the last phase, Android gets one more `pm clear`. The asymmetry is
deliberate: the fixture loader copies each fixture into a fresh `code_cache`
temp dir and never deletes it, which over many runs fills an emulator's `/data`
partition and breaks the next install with
`INSTALL_FAILED_INSUFFICIENT_STORAGE`. The iOS simulator does not exhibit the
exhaustion.

One gap, and it is not silent: `simctl` cannot address a physical iPhone, so a
physical iOS target is not reset and the run says so.

## `--parallel`, and what it is not

`--parallel` runs the **Android and iOS branches** concurrently — never one
branch per device. Two Android devices building at once share
`build/app/outputs` the same way the two platform branches shared
`build/unit_test_assets`, and that shared path is what crashed the tool. Within
a platform, devices run one after another.

Each branch writes its own `<platform>_summary.log`, created up front in
Android→iOS order so the layout is the same whichever branch finishes first.
The live view is tagged `[android] ` / `[ios] ` so two interleaved streams stay
readable; the per-suite log files stay unfiltered and untagged. A failing
branch neither masks nor short-circuits its sibling — both run, both report.

## Logs

One directory per invocation,
`test_logs/integration/run_<yyyyMMdd_HHmmss>_<pid>/`, holding `summary.log`,
one `<platform>_<device>_phase1.log` per device and one
`<platform>_<device>_<file>.log` per driven file. The per-device prefix is what
makes a matrix readable: a bare platform name would have two Android devices
overwriting each other's evidence.

The terminal gets the same stream minus the app's own noise, filtered by the
[`tests.noise`](../04-development/cli.md#tests) pattern; `--verbose` streams
every line instead.

## Flags and exit codes

See [`carina test integration`](../04-development/cli.md#carina-test-integration)
in the CLI reference for the full flag table and the exit-code contract.
