import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/check/check_command.dart';
import 'package:carina_cli/src/proc/process_host.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'recording_process_starter.dart';
import 'testing_project.dart' show RecordingStdout;

/// A pubspec whose app dependency pulls in the Flutter SDK.
const flutterPubspec = '''
name: app
environment:
  sdk: ^3.12.0
dependencies:
  flutter:
    sdk: flutter
''';

/// A pubspec whose only SDK dependency is a dev one.
const flutterTestPubspec = '''
name: plugin
environment:
  sdk: ^3.12.0
dev_dependencies:
  flutter_test:
    sdk: flutter
''';

/// A pubspec with no SDK dependency at all — carina_cli's shape.
const dartPubspec = '''
name: tool
environment:
  sdk: ^3.12.0
dependencies:
  args: ^2.7.0
''';

/// A temp directory the gate can be pointed at, removed when the test ends.
String checkRoot() {
  final directory = Directory.systemTemp.createTempSync('carina_static_');
  addTearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });
  return directory.path;
}

/// Writes a package at `<root>/<name>` carrying [pubspec] and [files].
///
/// [name] may be `.`, which is the shape the bare command checks.
void checkPackage(
  String root,
  String name, {
  required String pubspec,
  List<String> files = const ['lib/app.dart'],
}) {
  final dir = p.join(root, name);
  File(p.join(dir, 'pubspec.yaml'))
    ..createSync(recursive: true)
    ..writeAsStringSync(pubspec);
  for (final file in files) {
    File(p.join(dir, file))
      ..createSync(recursive: true)
      ..writeAsStringSync('void main() {}\n');
  }
}

/// The `.dart` files on disk under [directory], each NUL-terminated the way
/// `git ls-files -z` answers.
///
/// The fixture is never a git repository: enumerating the files it holds is
/// the same answer git would give for a tree whose sources are all tracked,
/// and which paths git really reports is
/// `test/check/tracked_dart_files_test.dart`'s question.
String trackedOnDisk(String directory) => [
  for (final entity in Directory(directory).listSync(recursive: true))
    if (entity is File && entity.path.endsWith('.dart'))
      '${p.relative(entity.path, from: directory)}\u0000',
].join();

/// Answers `git ls-files` from the files on disk and every tool with a
/// scripted exit code.
RecordingProcessStarter checkHost({
  int formatExit = 0,
  int analyzeExit = 0,
  int gitExit = 0,
  String gitStderr = '',
}) => RecordingProcessStarter((call) {
  if (call.executable == 'git') {
    return gitExit == 0
        ? scriptedProcess(stdout: [trackedOnDisk(call.workingDirectory!)])
        : scriptedProcess(stderr: [gitStderr], exitCode: gitExit);
  }
  return scriptedProcess(
    exitCode: call.arguments.first == 'format' ? formatExit : analyzeExit,
  );
});

/// Runs `carina check …` in process, with [starter] standing in for every
/// child process, and captures what it printed.
Future<({int code, String out})> runCheck(
  List<String> args,
  ProcessStarter starter,
) async {
  final printed = StringBuffer();
  final terminal = RecordingStdout();
  final runner = CommandRunner<int>('carina', 'check runner')
    ..argParser.addOption('root', defaultsTo: '.')
    ..addCommand(CheckCommand(starter: starter));
  final code = await IOOverrides.runZoned(
    () => runZoned(
      () => runner.run(args),
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => printed.writeln(line),
      ),
    ),
    stdout: () => terminal,
    stderr: () => terminal,
  );
  return (code: code ?? 0, out: '$printed${terminal.text}');
}
