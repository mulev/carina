import 'dart:io';

import 'package:path/path.dart' as p;

import '../new/flutter_toolchain.dart';
import '../proc/process_host.dart';

/// The `.dart` files the static gate must read under [packageDir], as paths
/// relative to it: everything git tracks, plus everything it does not track
/// and does not ignore.
///
/// This is the set `dart format .` would have visited, minus what gitignore
/// excludes: `dart format` honours no exclude mechanism — not `analyzer:`,
/// not `formatter:` — so naming the files is the only way to keep vendored
/// and generated Dart out of the gate. On fablum, `.` descended into 834
/// vendored SwiftPM files and reformatted 570 of them
/// (`fablum/validators.conf:13-17`).
///
/// `--exclude-standard` is what keeps those files out, not the index:
/// `build/` is gitignored in every tree this runs on (`carina/.gitignore:3`,
/// `carina/example/.gitignore:5`, `fablum/.gitignore:39`), so widening the
/// set to untracked files does not reopen that hole. The index is the wrong
/// filter for the job it was doing — a file that is untracked when the stage
/// runs is never formatted and never checked, so the gate records a pass for
/// a tree that fails the moment the file is committed. `--cached` is written
/// out rather than left implicit because `--others` changes git's default
/// set, and a reader should not have to know that.
///
/// Two filters sit on top of git's answer. A path with a dotted segment is
/// dropped because `dart format` skips dotted directories itself and cannot
/// parse what is inside carina's: `.bricks/carina_app/__brick__/lib/main.dart`
/// is a mustache template that makes the formatter exit 65
/// (`docs/04-development/new.md:166-171`) — it is tracked, and `--others`
/// does not bypass the filter that excludes it. A path with no file on disk
/// is dropped because a tracked file deleted from the worktree has no content
/// to format, and failing the gate for it reports a defect that does not
/// exist.
///
/// `-z` is not cosmetic: a shell row word-splits git's output, so a path with
/// a space in it silently becomes two arguments. NUL separation is what makes
/// the list exact.
///
/// Throws [ToolchainFailure] when git cannot answer — an unreadable file set
/// is a broken invocation, not a clean tree.
Future<List<String>> gateDartFiles(
  String packageDir, {
  required ProcessStarter starter,
}) async {
  // `capture` drains both streams concurrently and turns a missing `git`
  // into a non-zero exit code, so the probe needs neither a pipe-buffer
  // dance nor a `ProcessException` catch of its own.
  final git = await capture(starter, 'git', [
    'ls-files',
    '-z',
    '--cached',
    '--others',
    '--exclude-standard',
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
