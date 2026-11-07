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
  test('the real toolchain fails on a tracked file and passes once it is '
      'formatted, never reading the untracked one', () async {
    final directory = Directory.systemTemp.createTempSync('carina_gate_');
    addTearDown(() {
      if (directory.existsSync()) directory.deleteSync(recursive: true);
    });
    final root = directory.path;
    // The constraint is deliberately wide. The gate resolves `dart` through
    // `toolPath`, which falls back to the bare name outside an FVM tree, and
    // a temp directory is outside every tree — so the child SDK is whatever
    // the machine resolves there, not carina's pin. A fixture that named the
    // pinned version failed `dart pub get` on exactly that path.
    _write(root, 'pubspec.yaml', '''
name: gate_fixture
publish_to: none
environment:
  sdk: '>=3.0.0 <4.0.0'
''');
    _write(root, 'lib/badly_formatted.dart', 'int   add(int a,int b)=>a+b;\n');
    _write(root, 'lib/also_bad.dart', 'int   sub(int a,int b)=>a-b;\n');
    _run('dart', ['pub', 'get'], root);
    _run('git', ['init', '--quiet'], root);
    _run('git', ['add', 'pubspec.yaml', 'lib/badly_formatted.dart'], root);

    final dirty = await _check(root);

    expect(dirty.code, 1, reason: dirty.out);
    expect(dirty.out, contains('badly_formatted.dart'));

    _run('dart', ['format', 'lib/badly_formatted.dart'], root);
    final clean = await _check(root);

    expect(clean.code, 0, reason: clean.out);
    expect(
      File(p.join(root, 'lib', 'also_bad.dart')).readAsStringSync(),
      'int   sub(int a,int b)=>a-b;\n',
    );
  });
}
