# Changelog

All notable changes to Carina Garden are recorded here. The format is
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Scaffolded with `carina new`.
- `lib/carina.g.dart`, the generated config every carina app carries. `carina
  generate` writes it from `carina.yaml`, and it is committed like any other
  source; without it `carina doctor` fails on its first check.
- An About section on the help surface, showing the app version, support
  address and homepage from `lib/carina.g.dart`; the licence page now opens
  under the display name resolved for the device locale.

### Changed

- Both entrypoints take the app's id, display name, shake channel and
  User-Agent from `lib/carina.g.dart` instead of repeating them as literals.
