import 'dart:io';

import 'package:path/path.dart' as p;

import '../new/flutter_toolchain.dart';
import '../proc/process_host.dart';

/// The `.dart` files git tracks under [packageDir], as paths relative to it.
///
/// This is the set `dart format .` would have visited, minus everything git
/// does not track: `dart format` honours no exclude mechanism — not
/// `analyzer:`, not `formatter:` — so naming the files is the only way to keep
/// vendored and generated Dart out of the gate. On fablum, `.` descended into
/// 834 vendored SwiftPM files and reformatted 570 of them
/// (`fablum/validators.conf:13-17`).
///
/// Two filters sit on top of git's answer. A path with a dotted segment is
/// dropped because `dart format` skips dotted directories itself and cannot
/// parse what is inside carina's: `.bricks/carina_app/__brick__/lib/main.dart`
/// is a mustache template that makes the formatter exit 65
/// (`docs/04-development/new.md:166-171`). A path with no file on disk is
/// dropped because a tracked file deleted from the worktree has no content to
/// format, and failing the gate for it reports a defect that does not exist.
///
/// `-z` is not cosmetic: a shell row word-splits git's output, so a tracked
/// path with a space in it silently becomes two arguments. NUL separation is
/// what makes the list exact.
///
/// Throws [ToolchainFailure] when git cannot answer — an unreadable tracked
/// set is a broken invocation, not a clean tree.
Future<List<String>> trackedDartFiles(
  String packageDir, {
  required ProcessStarter starter,
}) async {
  // `capture` drains both streams concurrently and turns a missing `git`
  // into a non-zero exit code, so the probe needs neither a pipe-buffer
  // dance nor a `ProcessException` catch of its own.
  final git = await capture(starter, 'git', [
    'ls-files',
    '-z',
    '--',
    '*.dart',
  ], workingDirectory: packageDir);
  if (git.exitCode != 0) {
    throw ToolchainFailure('git ls-files', git.exitCode, git.stderr.trim());
  }
  return [
    for (final path in git.stdout.split('\u0000'))
      if (path.isNotEmpty &&
          !p.split(path).any((segment) => segment.startsWith('.')) &&
          File(p.join(packageDir, path)).existsSync())
        path,
  ];
}
