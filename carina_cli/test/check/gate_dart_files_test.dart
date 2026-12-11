import 'dart:io';

import 'package:carina_cli/src/check/gate_dart_files.dart';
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
/// `git add` is enough: git reads the index for the tracked half and the
/// worktree for the untracked one, so no commit is needed and the fixture
/// stays fast.
String _repo() {
  final directory = Directory.systemTemp.createTempSync('carina_gate_files_');
  addTearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });
  final root = directory.path;
  _write(root, '.gitignore', 'build/\n');
  _write(root, 'lib/kept.dart', 'void kept() {}\n');
  _write(root, 'lib/untracked.dart', 'void untracked() {}\n');
  _write(root, 'lib/two words.dart', 'void spaced() {}\n');
  _write(root, 'build/vendored.dart', 'void vendored() {}\n');
  _write(root, '.bricks/app/__brick__/lib/main.dart', 'class {{Name}} {}\n');
  _write(root, 'README.md', 'not dart\n');
  _git(['init', '--quiet'], root);
  _git(['add', '.gitignore', 'lib/kept.dart', 'README.md'], root);
  _git(['add', '--force', '.bricks/app/__brick__/lib/main.dart'], root);
  return root;
}

void main() {
  test('the set is the tracked files plus the untracked, unignored '
      'ones', () async {
    final root = _repo();

    final files = await gateDartFiles(root, starter: Process.start);

    expect(
      files,
      unorderedEquals(const [
        'lib/kept.dart',
        'lib/untracked.dart',
        'lib/two words.dart',
      ]),
    );
  });

  test('git is asked for the index and the worktree in one call', () async {
    final root = _repo();
    late List<String> asked;

    await gateDartFiles(
      root,
      starter: (executable, arguments, {workingDirectory, environment}) {
        asked = arguments;
        return Process.start(
          executable,
          arguments,
          workingDirectory: workingDirectory,
          environment: environment,
        );
      },
    );

    expect(asked, containsAll(['--cached', '--others', '--exclude-standard']));
  });

  test('a dotted segment is still dropped', () async {
    final root = _repo();

    final files = await gateDartFiles(root, starter: Process.start);

    expect(files, isNot(contains('.bricks/app/__brick__/lib/main.dart')));
  });

  test('drops a tracked file deleted from the worktree', () async {
    final root = _repo();
    _write(root, 'lib/gone.dart', 'void gone() {}\n');
    _git(['add', 'lib/gone.dart'], root);
    File(p.join(root, 'lib', 'gone.dart')).deleteSync();

    final files = await gateDartFiles(root, starter: Process.start);

    expect(files, isNot(contains('lib/gone.dart')));
  });

  test('a path with a space survives intact', () async {
    final root = _repo();

    final files = await gateDartFiles(root, starter: Process.start);

    expect(files, contains('lib/two words.dart'));
  });

  test('a directory that is not a repository fails with git\'s words', () {
    final directory = Directory.systemTemp.createTempSync('carina_norepo_');
    addTearDown(() => directory.deleteSync(recursive: true));

    expect(
      () => gateDartFiles(directory.path, starter: Process.start),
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
      () => gateDartFiles(
        root,
        starter: (executable, arguments, {workingDirectory, environment}) =>
            throw ProcessException(executable, arguments, 'No such file', 2),
      ),
      throwsA(isA<ToolchainFailure>()),
    );
  });
}
