import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/proc/process_host.dart';
import 'package:carina_cli/src/testing/test_command.dart';
import 'package:path/path.dart' as p;

import 'recording_process_starter.dart';
import 'sample_app.dart';

/// A temp app whose `carina.yaml` carries [tests], with a `.dart_tool`
/// package config only when [resolved] is true.
///
/// The copy is never a git repository, which is why the `git ls-files` probe
/// is answered by a fake starter and never by the machine's real git.
TargetApp appWithTests({String tests = '', bool resolved = true}) {
  final app = copySampleApp();
  if (tests.isNotEmpty) {
    final file = File(app.carinaYaml);
    file.writeAsStringSync('${file.readAsStringSync()}\n$tests\n');
  }
  if (resolved) {
    File(p.join(app.root, '.dart_tool', 'package_config.json'))
      ..createSync(recursive: true)
      ..writeAsStringSync('{"configVersion": 2, "packages": []}');
  }
  return app;
}

/// A host answering every tool a test suite runs, with nothing spawned.
///
/// [tracked] is the exit code of `git ls-files --error-unmatch pubspec.lock`
/// and [noGit] makes that probe throw the way a machine with no `git` does;
/// [enforced] is `flutter pub get --enforce-lockfile`'s exit code; [prints]
/// is what `flutter test` writes before exiting with [testExit].
RecordingProcessStarter testHost({
  int tracked = 0,
  int enforced = 0,
  int testExit = 0,
  List<String> prints = const [],
  bool noGit = false,
}) => RecordingProcessStarter((call) {
  if (call.executable == 'git') {
    if (noGit) {
      throw ProcessException('git', call.arguments, 'No such file', 2);
    }
    return scriptedProcess(exitCode: tracked);
  }
  if (call.arguments.first == 'pub') {
    return scriptedProcess(
      stderr: const ['pubspec.lock does not match pubspec.yaml'],
      exitCode: enforced,
    );
  }
  return scriptedProcess(stdout: prints, exitCode: testExit);
});

/// `carina test …` started but not awaited, with [interrupts] as its signal
/// source.
///
/// The awaiting form cannot raise a signal mid-run: by the time it returns,
/// the child it would have interrupted has already been reaped.
({Future<int?> code, RecordingStdout terminal}) startCarinaTest(
  List<String> args,
  ProcessStarter starter,
  Stream<ProcessSignal> interrupts,
) {
  final terminal = RecordingStdout();
  final runner = CommandRunner<int>('carina', 'test runner')
    ..argParser.addOption('root', defaultsTo: '.')
    ..addCommand(
      TestCommand(starter: starter, interrupts: interrupts, hostIsMacOS: true),
    );
  final code = IOOverrides.runZoned(
    () => runZoned(
      () => runner.run(args),
      zoneSpecification: ZoneSpecification(print: (_, _, _, _) {}),
    ),
    stdout: () => terminal,
    stderr: () => terminal,
  );
  return (code: code, terminal: terminal);
}

/// Runs `carina test …` in process, with [starter] standing in for every
/// child process, and captures what it printed.
///
/// The host is a Mac whatever machine runs the suite: every fixture app ships
/// an iOS project, and its iOS branch is what these cases drive.
///
/// `stdout` and `stderr` are captured alongside `print`: a suite streams its
/// child's output to the terminal and the resolution refuses on `stderr`, so
/// a case that only read `print` would miss both.
Future<({int code, String out})> runCarinaTest(
  List<String> args,
  ProcessStarter starter,
) async {
  final printed = StringBuffer();
  final terminal = RecordingStdout();
  final runner = CommandRunner<int>('carina', 'test runner')
    ..argParser.addOption('root', defaultsTo: '.')
    ..addCommand(TestCommand(starter: starter, hostIsMacOS: true));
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

/// A [Stdout] stand-in that keeps everything written to it.
///
/// Doubles as the `terminal` a `SuiteRunner` streams to and as the `stdout`
/// and `stderr` an [IOOverrides] zone hands a command — the only way to read
/// back a line that went straight to the terminal rather than through
/// `print`.
class RecordingStdout implements Stdout {
  final StringBuffer _written = StringBuffer();

  /// Everything written so far.
  String get text => _written.toString();

  @override
  void write(Object? object) => _written.write(object);

  @override
  void writeln([Object? object = '']) => _written.writeln(object);

  /// Answers the rest of the [Stdout] surface, none of which a command on
  /// this path touches.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
