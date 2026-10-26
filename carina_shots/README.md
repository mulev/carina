# carina_shots

Store-asset capture for apps built on [carina](https://pub.dev/packages/carina).
It photographs a running app, on a real device or simulator, in every locale
the app ships, and fails the run rather than saving a picture a store may
reject.

```yaml
dev_dependencies:
  carina_shots: ^0.0.1
```

**A `dev_dependency`, never a dependency.** This package depends on
`flutter_test`, which belongs in no app's release graph. Putting it under
`dependencies` ships the test framework to users.

## What it ships, and what it does not

Carina owns the mechanism: the shot contract, the scene contract, the locale
sweep, the readiness waits, the guards and the host handshake. The app owns
the content: which shots exist, what each scene arranges, what the fixture
holds, which locales the store lists. Nothing app-shaped is in here, which is
why every one of them arrives as a parameter of `runShotCapture`.

The host half — resolving a device, freezing its status bar, staging the
fixtures, running `flutter drive`, delivering the PNGs — is `carina shots` in
`carina_cli`. It is pure Dart and is not installed from here.

## The two entrypoints an app writes

`carina new --integration-tests` scaffolds both; an older app copies them from
[the doc page](https://github.com/mulev/carina/blob/main/docs/04-development/store-assets.md).

- `integration_test/store_assets_test.dart` calls `runShotCapture` with the
  app's scenes, fixture, locales and guards.
- `test_driver/store_assets_driver.dart` calls `serveShotCaptures` with a
  `FlutterDriver` connection, so the host takes the picture.

Then:

```sh
carina shots --locales en,de,fr
```

Full reference: [store-assets.md](https://github.com/mulev/carina/blob/main/docs/04-development/store-assets.md).
