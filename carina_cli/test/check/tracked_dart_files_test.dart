import 'dart:io';

import 'package:carina_cli/src/check/tracked_dart_files.dart';
import 'package:carina_cli/src/new/flutter_toolchain.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// Writes [content] to [path] under [root], creating the directories it needs.
void _write(String root, String path, String content) =>
    File(p.join(root, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);

ProcessResult _git(List<String> arguments, String directory) {
  final result = Process.runSync('git', arguments, workingDirectory: directory);
  if (result.exitCode != 0) {
    fail(
      'git ${arguments.join(' ')} exited ${result.exitCode}\n'
      '${result.stdout}\n${result.stderr}',
    );
  }
  return result;
}

/// A throwaway repository carrying one of every case the filters decide.
///
/// `git add` is enough: `git ls-files` reads the index, so no commit is
/// needed and the fixture stays fast.
String _repo() {
  final directory = Directory.systemTemp.createTempSync('carina_tracked_');
  addTearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });
  final root = directory.path;
  _write(root, '.gitignore', 'build/\n');
  _write(root, 'lib/kept.dart', 'void kept() {}\n');
  _write(root, 'lib/untracked.dart', 'void untracked() {}\n');
  _write(root, 'build/vendored.dart', 'void vendored() {}\n');
  _write(root, '.bricks/app/__brick__/lib/main.dart', 'class {{Name}} {}\n');
  _write(root, 'README.md', 'not dart\n');
  _git(['init', '--quiet'], root);
  _git(['add', '.gitignore', 'lib/kept.dart', 'README.md'], root);
  _git(['add', '--force', '.bricks/app/__brick__/lib/main.dart'], root);
  return root;
}

void main() {
  test('lists only tracked, undotted, present .dart files', () async {
    final root = _repo();

    final files = await trackedDartFiles(root, starter: Process.start);

    expect(files, ['lib/kept.dart']);
  });

  test('drops a tracked file deleted from the worktree', () async {
    final root = _repo();
    _write(root, 'lib/gone.dart', 'void gone() {}\n');
    _git(['add', 'lib/gone.dart'], root);
    File(p.join(root, 'lib', 'gone.dart')).deleteSync();

    final files = await trackedDartFiles(root, starter: Process.start);

    expect(files, ['lib/kept.dart']);
  });

  test('a directory that is not a repository fails with git\'s words', () {
    final directory = Directory.systemTemp.createTempSync('carina_norepo_');
    addTearDown(() => directory.deleteSync(recursive: true));

    expect(
      () => trackedDartFiles(directory.path, starter: Process.start),
      throwsA(
        isA<ToolchainFailure>()
            .having((failure) => failure.step, 'step', contains('git'))
            .having(
              (failure) => failure.stderr,
              'stderr',
              contains('not a git repository'),
            ),
      ),
    );
  });

  test('a missing git is a toolchain failure, not an escaped exception', () {
    final root = _repo();

    expect(
      () => trackedDartFiles(
        root,
        starter: (executable, arguments, {workingDirectory, environment}) =>
            throw ProcessException(executable, arguments, 'No such file', 2),
      ),
      throwsA(isA<ToolchainFailure>()),
    );
  });
}
