import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// The Xcode DerivedData entries whose workspace lives under [workspaceRoot].
///
/// Xcode names an entry `<WorkspaceName>-<hash>` and records the absolute path
/// it was built for in `info.plist`'s `WorkspacePath`. That recorded path is
/// the only reliable way back: the hash is not reversible, and a timestamp
/// window would match whatever else the machine happened to be building.
/// Matching on the recorded path means a concurrent build of any other project
/// — including another carina app in another temp tree — is never touched.
///
/// Every entry is probed rather than prefiltered by modification time: a time
/// window is a second thing to be wrong about, and the probe is one `plutil`
/// call. An entry with no `info.plist`, or one without the key, is skipped
/// rather than treated as a match — `plutil` exits non-zero for both.
///
/// Empty off macOS, where DerivedData does not exist and the generated app's
/// iOS branch does not run.
List<Directory> derivedDataFor(String workspaceRoot, {Directory? derivedData}) {
  if (!Platform.isMacOS) return const [];
  final root =
      derivedData ??
      Directory(
        p.join(
          Platform.environment['HOME']!,
          'Library',
          'Developer',
          'Xcode',
          'DerivedData',
        ),
      );
  if (!root.existsSync()) return const [];
  return [
    for (final entry in root.listSync().whereType<Directory>())
      if (_workspaceOf(entry) case final workspace?)
        if (p.isWithin(workspaceRoot, workspace)) entry,
  ];
}

/// The workspace path [entry] records, or null when it records none.
///
/// Two places, because Xcode writes two kinds of container per app.
/// `flutter build ios` opens `Runner.xcworkspace`, whose container carries
/// `info.plist`; the same build also resolves packages through the project's
/// implicit `Runner.xcodeproj/project.xcworkspace`, and that container never
/// receives an `info.plist` — only the build system's own workspace record
/// names its path. Reading just the plist leaves one dead container per
/// generated app behind, measured at 296 KB and 460 KB for the two cases of
/// `carina_new_validates_test.dart`.
String? _workspaceOf(Directory entry) =>
    _recordedInInfoPlist(entry) ?? _recordedInBuildCache(entry);

/// `info.plist`'s `WorkspacePath`, or null when the file or the key is absent
/// — `plutil` exits non-zero for both.
String? _recordedInInfoPlist(Directory entry) {
  final read = Process.runSync('/usr/bin/plutil', [
    '-extract',
    'WorkspacePath',
    'raw',
    '-o',
    '-',
    p.join(entry.path, 'info.plist'),
  ]);
  if (read.exitCode != 0) return null;
  return (read.stdout as String).trim();
}

/// The `path` of the first workspace in [entry]'s build-system cache.
///
/// A cache this far inside Xcode's layout is read defensively: a shape this
/// code does not recognise means "no match", never a throw inside a teardown.
String? _recordedInBuildCache(Directory entry) {
  final cache = Directory(
    p.join(
      entry.path,
      'Build',
      'Intermediates.noindex',
      'XCBuildData',
      'PIFCache',
      'workspace',
    ),
  );
  if (!cache.existsSync()) return null;
  for (final record in cache.listSync().whereType<File>()) {
    try {
      final decoded = jsonDecode(record.readAsStringSync());
      if (decoded case {'path': final String recorded}) return recorded;
    } on FormatException {
      continue;
    }
  }
  return null;
}
