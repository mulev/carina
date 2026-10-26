# Carina

An opinionated, domain-agnostic Flutter application framework: bootstrap,
design system, adaptive layout, observability and a generic item/collection
layer, so a new app starts from a working chassis instead of a blank
`main.dart`.

[![pub package](https://img.shields.io/pub/v/carina.svg)](https://pub.dev/packages/carina)
[![Code Quality](https://github.com/mulev/carina/actions/workflows/quality.yml/badge.svg)](https://github.com/mulev/carina/actions/workflows/quality.yml)
[![Tests](https://github.com/mulev/carina/actions/workflows/test.yml/badge.svg)](https://github.com/mulev/carina/actions/workflows/test.yml)

## Status

Pre-1.0 and unstable. The public API will change without a deprecation period
until a 1.0 tag exists, so pin an exact version if you depend on it today.

Carina is being extracted from a shipping application one facet at a time. The
import paths below are reserved now and filled in phase by phase; a facet that
has not landed yet exports nothing. [`docs/README.md`](docs/README.md) states
what exists today, and
[`docs/02-architecture/package-layout.md`](docs/02-architecture/package-layout.md)
maps every facet to the phase that fills it.

## Quick start

```sh
flutter pub add carina
```

Carina is imported one facet at a time, so an app that never calls a facet does
not compile it in:

```dart
import 'package:carina/design_system.dart';
import 'package:carina/collection.dart';
```

An app's entry point is one call, and the config it passes:

```dart
import 'package:carina/carina.dart';

void main() => runCarina(
  CarinaConfig(
    appId: 'dev.madbunnies.fablum',
    appName: 'Fablum',
    slots: CarinaSlots(home: (context) => const HomeScreen()),
  ),
);
```

That boots the binding, the orientation lock, the error surface, the services
you register and the startup trace, then mounts the shell behind a splash gate.
[`docs/02-architecture/bootstrap.md`](docs/02-architecture/bootstrap.md)
describes the order and the five ways an app overrides it.

## Tooling

An app declares its identity once, in a `carina.yaml` at its root, and the
companion command line turns that into Dart and checks the rest of the project
against it:

```sh
dart pub global activate carina_cli
carina generate   # writes lib/carina.g.dart
carina doctor     # reports where the project disagrees with carina.yaml
```

`carina_cli` is pure Dart — activating it does not resolve the Flutter SDK.
[`docs/04-development/cli.md`](docs/04-development/cli.md) holds the field
reference, the generated-config contract and the full list of doctor checks.

## Docs

- [Documentation index](docs/README.md) — what is documented, and where.
- [Package layout](docs/02-architecture/package-layout.md) — where source,
  barrels, tests and docs live, and which facet belongs to which phase.

## Contributing

Issues and pull requests are welcome. [`CONTRIBUTING.md`](CONTRIBUTING.md)
covers setup, the code style the analyzer enforces, and what a reviewable
change looks like. Everyone taking part is held to the
[Code of Conduct](CODE_OF_CONDUCT.md).

Carina never depends on `package:flureadium`, which is LGPL-3.0. Where a
reading capability is needed, carina declares a contract and the application
supplies the implementation — `test/package/no_flureadium_import_test.dart`
enforces that rule on every change.

## License

BSD 3-Clause. See [`LICENSE`](LICENSE) for the terms, and [`NOTICE.md`](NOTICE.md)
for the provenance of the code and the relicense that brought it here.
