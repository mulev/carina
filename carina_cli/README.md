# carina_cli

Command-line tooling for apps built on [carina](https://pub.dev/packages/carina).

```sh
dart pub global activate carina_cli
```

`carina_cli` is pure Dart. It declares no dependency on `carina` and none on
Flutter, so activating it does not resolve the Flutter SDK to install a tool
that never renders a widget.

## Commands

| Command | Does |
|---|---|
| `carina new` | Scaffolds a runnable carina app, with the subsystems named on the command line. |
| `carina generate` | Writes the app's `lib/carina.g.dart` from its `carina.yaml`. |
| `carina sync` | Writes `carina.yaml`'s identity into `pubspec.yaml` and every native project. |
| `carina doctor` | Reports where the app's native projects, dependencies and wiring disagree with `carina.yaml`. |
| `carina shots` | Photographs the app on a device, in every locale, for a store listing. |

Every command takes `--root`, the app directory to operate on; it defaults to
the current directory. `carina new` creates its app inside that directory.

```sh
carina new my_app
cd my_app
carina doctor
```

`new` leaves the app generated, synced and formatted, so the doctor has
nothing to report on the tree it hands back.

## carina.yaml

One file at the app's root declares the app's identity once — name, version,
bundle id, application id, platform-channel prefix, User-Agent — and the
subsystems the app initialises. `carina generate` turns it into Dart constants;
`carina doctor` checks the rest of the project against it.

The field reference, the generated-config contract and the full list of doctor
checks live in
[`docs/04-development/cli.md`](https://github.com/mulev/carina/blob/main/docs/04-development/cli.md).

## Licence

BSD 3-Clause. See [LICENSE](LICENSE).
