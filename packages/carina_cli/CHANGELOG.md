# Changelog

## 0.1.1

- `carina check static` fails when an app's `lib/carina.g.dart` was not
  regenerated after `carina.yaml` changed, or is missing. The app would
  otherwise compile the old values. Until now only `carina doctor` reported
  it, and no gate runs doctor.
- `carina test native` now asks which simulator to use when several are
  booted and a terminal is attached, the same as `carina test integration`.
  It used to take the first one without asking. It asks before the Android
  tests start rather than once they finish.
- The device prompt (`carina test`, `carina run`) shows its list and question
  on the terminal even when output is redirected. Under `./validate`, which
  sends output to a log, it used to wait for an answer to a question nobody
  could see.

## 0.1.0

First release. Installs the `carina` executable for apps built on carina:

- `carina new` scaffolds a runnable app with the subsystems named on the
  command line. It pins the app's Flutter version in `.fvmrc` and hands back
  a tree that is already generated, synced and formatted.
- `carina generate` writes `lib/carina.g.dart` from the app's `carina.yaml`.
- `carina sync` writes the identity and toolchain declared in `carina.yaml`
  into `pubspec.yaml`, the native projects and the CI workflows. Leftovers
  from an earlier identity are listed, never deleted. A second run changes
  nothing, and `--dry-run` exits 1 when the tree has drifted.
- `carina doctor` reports where the project disagrees with `carina.yaml`,
  and writes nothing.
- `carina check static` formats the Dart files git tracks, then analyzes.
- `carina test` runs the `unit`, `native` and `integration` suites, or `all`
  of them, fastest first.
- `carina run` launches the app in debug mode with the session saved to a
  transcript. `carina devices` lists the devices carina would pick.
- `carina shots` photographs the app for a store listing, in every locale,
  through `carina_shots`.
- `carina l10n` maintains translations: `update` writes ARB files, `review`
  briefs a per-locale review, and `ios` and `ios-strings` wire the locales
  into the iOS project.

Pure Dart. Depends on neither Flutter nor `carina`.
