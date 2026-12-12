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

Carina was extracted from a shipping application one facet at a time, and all
seventeen are in. [`docs/README.md`](../../docs/README.md) states what is documented
and where;
[`docs/02-architecture/package-layout.md`](../../docs/02-architecture/package-layout.md)
maps every facet to its source, barrel and tests.

## Quick start

Three commands to a running app:

```sh
dart pub global activate carina_cli
carina new garden_log --org dev.example --item plant --store
cd garden_log && flutter run
```

`carina new` writes the platform projects, an app that boots, and the repo
tooling that checks it — `./validate run phase-exit` passes on the tree it
just generated. The subsystems are chosen at generation time, so an app that
never asked for a paywall has no import of one.

[`docs/getting-started/`](../../docs/getting-started/installation.md) walks it in
four pages: installing, generating, `carina.yaml`, and the first run.

The generated `lib/main.dart` is one call and the config it passes:

```dart
import 'package:carina/carina.dart';

void main() => runCarina(
  CarinaConfig(
    appId: 'dev.example.garden_log',
    appName: 'Garden Log',
    slots: CarinaSlots(home: (context) => const PlantCollectionScreen()),
  ),
);
```

Carina is imported one facet at a time, so an app that never calls a facet
does not compile it in:

```dart
import 'package:carina/design_system.dart';
import 'package:carina/collection.dart';
```

That claim is measured, not asserted. `example/` is a working garden app —
`example/test/opt_in_cost_test.dart` builds it twice, once with every
subsystem registered and once with none, and fails if a facet the second build
never named contributes a byte to its Dart snapshot.

A vendor plugin ships outside carina, because no import boundary can hold one
back: a plugin registers natively in every app that depends on the package
declaring it
([why](../../docs/02-architecture/overview.md#the-plugin-problem)). So the
Firebase-backed observability adapters are a package of their own,
[`carina_firebase`](../carina_firebase/README.md), added by name by the apps that
report to Firebase, and the `in_app_purchase`-backed store adapter is
[`carina_iap`](../carina_iap/README.md), added by name by the apps that sell
something.

Six plugins stay, because they bind the platform rather than a vendor:
`path_provider`, `shared_preferences`, `url_launcher`, `connectivity_plus`,
`device_info_plus` and `permission_handler`. There is no single right crash
reporter, but there is one right way to find the cache directory. That line
is a test — `test/pubspec_plugin_policy_test.dart` fails on any other plugin
in the pubspec, and on a listed one that is no longer a dependency.

`runCarina` boots the binding, the orientation lock, the error surface, the
services you register and the startup trace, then mounts the shell behind a
splash gate.
[`docs/02-architecture/bootstrap.md`](../../docs/02-architecture/bootstrap.md)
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
[`docs/04-development/cli.md`](../../docs/04-development/cli.md) holds the field
reference, the generated-config contract and the full list of doctor checks.

## Docs

- [Documentation index](../../docs/README.md) — what is documented, and where.
- [Package layout](../../docs/02-architecture/package-layout.md) — where source,
  barrels, tests and docs live, and which facet belongs to which phase.

## Contributing

Issues and pull requests are welcome. [`CONTRIBUTING.md`](../../CONTRIBUTING.md)
covers setup, the code style the analyzer enforces, and what a reviewable
change looks like. Everyone taking part is held to the
[Code of Conduct](../../CODE_OF_CONDUCT.md).

Carina never depends on `package:flureadium`, which is LGPL-3.0. Where a
reading capability is needed, carina declares a contract and the application
supplies the implementation — `test/package/no_flureadium_import_test.dart`
enforces that rule on every change.

## License

BSD 3-Clause. See [`LICENSE`](LICENSE) for the terms, and [`NOTICE.md`](NOTICE.md)
for the provenance of the code and the relicense that brought it here.
