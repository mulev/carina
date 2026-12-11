import 'dart:io';

import 'package:path/path.dart' as p;

/// The `flutter`/`dart` to run for the app at [appRoot].
///
/// `<app>/.fvm/flutter_sdk` is what `fvm install` links and what `~/.fvm-shim`
/// and direnv both resolve; reading it here is the same answer those give, not
/// a second mechanism. A tree without the link — no fvm on the machine — falls
/// back to the bare name, which is what every call did before.
///
/// The hit is absolute, because `Process.start` and `Process.run` resolve a
/// relative executable against the child's `workingDirectory` while
/// `File.existsSync` resolves it against this process's — and `--root .` makes
/// [appRoot] relative, so the two disagreed by exactly one path segment. Not
/// normalized: `p.normalize` collapses `..` textually, while `File` and the
/// process APIs resolve it through the symlinks on the way.
///
/// Only SDK tools go through this. `xcrun`, `adb`, `gradlew` and `pgrep` are
/// not in the pinned SDK and stay bare names.
String toolPath(String tool, String appRoot) {
  final linked = p.absolute(
    p.join(appRoot, '.fvm', 'flutter_sdk', 'bin', tool),
  );
  return File(linked).existsSync() ? linked : tool;
}
