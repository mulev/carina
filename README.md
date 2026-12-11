# Carina

This repo holds carina, an opinionated Flutter application framework, and four
packages built alongside it: the `carina` command, a store-screenshot rig and
two adapters. Each lives under `packages/` and publishes from its own
directory. The Flutter packages resolve together as one pub workspace from the
root `pubspec.yaml`.

| Package | What it is | pub.dev |
|---|---|---|
| [`carina`](packages/carina/README.md) | The framework: bootstrap, design system, adaptive layout, observability and a generic item/collection layer. | [published](https://pub.dev/packages/carina) |
| [`carina_cli`](packages/carina_cli/README.md) | The `carina` command: scaffolding, `carina.yaml` generation and sync, diagnostics, test and device runners, store screenshots and translations. | not yet |
| [`carina_shots`](packages/carina_shots/README.md) | Store-asset capture: photographs an app in every locale. | not yet |
| [`carina_iap`](packages/carina_iap/README.md) | A carina `PurchaseStore` backed by `in_app_purchase`. | not yet |
| [`carina_firebase`](packages/carina_firebase/README.md) | Firebase-backed implementations of carina's observability interfaces. | not yet |

[`packages/carina/example/`](packages/carina/example/) is the reference app.
The docs start at [`docs/README.md`](docs/README.md), and
[`CONTRIBUTING.md`](CONTRIBUTING.md) covers setup.

## License

BSD 3-Clause. See [`LICENSE`](LICENSE). Each package carries its own copy.
