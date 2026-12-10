# Changelog

## 0.1.0

First release.

- `runShotCapture` walks every locale and scene an app declares, waits for
  each screen to settle, has the host photograph it, and reports what it
  captured. The shot list, the scenes, the fixtures and the locales come from
  the app.
- `package:carina_shots/host.dart` is the host half on its own:
  `serveShotCaptures` and the screenshot command, with no `flutter_test` in
  its import graph, so a driver compiled for the plain Dart VM can import it.
  The main library exports it as well.

Add it as a `dev_dependency`. It depends on `flutter_test`, which has no
place in a release build.
