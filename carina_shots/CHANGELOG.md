# Changelog

## 0.1.0

- First release. `runShotCapture` walks every locale and every scene an app
  declares, holds each finished screen still while the host photographs the
  device, and reports what it captured. The shot contract, the scene
  contract, the locale sweep, the readiness waits, the guards and the host
  handshake ship here; the shot list, the scenes, the fixtures and the locale
  set stay in the app.
- `package:carina_shots/host.dart` carries the host half on its own:
  `serveShotCaptures` and the screenshot command, with no `flutter_test` in
  its graph. The driver program a capture starts is compiled for the plain
  Dart VM, where the umbrella library crashes the front end in the FFI
  transformer — a crash that names neither the import nor the package — so
  `carina new`'s driver template imports the narrow library. The umbrella
  still exports everything it did, this one included.
