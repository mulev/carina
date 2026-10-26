# Changelog

## Unreleased

- First release. `carina generate` writes an app's `lib/carina.g.dart` from its
  `carina.yaml`, and `carina doctor` reports where the app's native projects,
  dependencies and wiring disagree with that file.
- `carina sync` writes the identity in `carina.yaml` into `pubspec.yaml` and
  the six native projects, then reports the leftovers it cannot fix: orphan
  IDE files, reverse-DNS tokens from a previous identity and Kotlin package
  directories that no longer match the application id. Running it twice
  changes nothing the second time; `--dry-run` exits 1 when a tree has
  drifted.
