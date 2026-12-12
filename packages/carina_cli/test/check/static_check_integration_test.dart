@Timeout(Duration(minutes: 5))
library;

import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/carina_command_runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/testing_project.dart' show RecordingStdout;

ProcessResult _run(String executable, List<String> arguments, String root) {
  final result = Process.runSync(executable, arguments, workingDirectory: root);
  if (result.exitCode != 0) {
    fail(
      '$executable ${arguments.join(' ')} exited ${result.exitCode}\n'
      '${result.stdout}\n${result.stderr}',
    );
  }
  return result;
}

void _write(String root, String path, String content) =>
    File(p.join(root, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);

/// A package the real gate can be pointed at, with one tracked, correctly
/// formatted Dart file and a `build/` directory git ignores.
///
/// The SDK constraint is deliberately wide. The gate resolves `dart` through
/// `toolPath`, which falls back to the bare name outside an FVM tree, and a
/// temp directory is outside every tree — so the child SDK is whatever the
/// machine resolves there, not carina's pin. A fixture that named the pinned
/// version failed `dart pub get` on exactly that path.
String _fixture() {
  final directory = Directory.systemTemp.createTempSync('carina_gate_');
  addTearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });
  final root = directory.path;
  _write(root, 'pubspec.yaml', '''
name: gate_fixture
publish_to: none
environment:
  sdk: '>=3.0.0 <4.0.0'
''');
  _write(root, '.gitignore', 'build/\n');
  _write(root, 'lib/kept.dart', 'int add(int a, int b) => a + b;\n');
  _run('dart', ['pub', 'get'], root);
  _run('git', ['init', '--quiet'], root);
  _run('git', ['add', 'pubspec.yaml', '.gitignore', 'lib/kept.dart'], root);
  return root;
}

/// Runs the real command over [root] and returns its exit code and output.
Future<({int code, String out})> _check(String root) async {
  final printed = StringBuffer();
  final terminal = RecordingStdout();
  final code = await IOOverrides.runZoned(
    () => runZoned(
      () => CarinaCommandRunner().run(['check', 'static', '--root', root]),
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => printed.writeln(line),
      ),
    ),
    stdout: () => terminal,
    stderr: () => terminal,
  );
  return (code: code ?? 0, out: '$printed${terminal.text}');
}

void main() {
  test('the real toolchain fails on an untracked file and passes once it is '
      'formatted', () async {
    final root = _fixture();
    _write(root, 'lib/untracked.dart', 'int   sub(int a,int b)=>a-b;\n');

    final dirty = await _check(root);

    expect(dirty.code, 1, reason: dirty.out);
    expect(dirty.out, contains('untracked.dart'));

    _run('dart', ['format', 'lib/untracked.dart'], root);
    final clean = await _check(root);

    expect(clean.code, 0, reason: clean.out);
  });

  test('an untracked file under an ignored directory is left alone', () async {
    final root = _fixture();
    _write(root, 'build/vendored.dart', 'int   mul(int a,int b)=>a*b;\n');

    final run = await _check(root);

    expect(run.code, 0, reason: run.out);
    expect(
      File(p.join(root, 'build', 'vendored.dart')).readAsStringSync(),
      'int   mul(int a,int b)=>a*b;\n',
    );
  });
}
