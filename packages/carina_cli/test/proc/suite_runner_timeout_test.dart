import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/proc/suite_runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';

/// Its own file rather than a group in `suite_runner_test.dart`: that one is
/// already 270 lines, and the deadline is a behaviour of its own — the one
/// place this epic kills a process tree without a Ctrl-C.
RunLog _runLog() {
  final workspace = Directory.systemTemp.createTempSync('carina_deadline_');
  addTearDown(() => workspace.deleteSync(recursive: true));
  return RunLog.create(appRoot: workspace.path, kind: 'all');
}

/// A child that prints nothing and never exits.
ScriptedProcess _neverExits() =>
    (stdout: const [], stderr: const [], exitCode: Completer<int>().future);

void main() {
  late RunLog log;
  late IOSink terminal;
  late File terminalFile;

  setUp(() {
    log = _runLog();
    terminalFile = File(p.join(log.directory.path, 'terminal.txt'));
    terminal = terminalFile.openWrite();
  });

  Future<String> terminalText() async {
    await terminal.flush();
    return terminalFile.readAsStringSync();
  }

  test('the default deadline is 45 minutes', () {
    // The longest single child this epic has measured is the example's iOS
    // device phase at 30m 20s; fablum's unit suite passes in 5m 5s.
    expect(defaultSuiteTimeout, const Duration(minutes: 45));
  });

  test('a child that never exits is killed and reported as not run', () async {
    final starter = RecordingProcessStarter(
      (call) => call.executable == 'pgrep'
          ? scriptedProcess(exitCode: 1)
          : _neverExits(),
    );
    final runner = SuiteRunner(
      starter: starter.call,
      log: log,
      terminal: terminal,
      // A whole second rather than fifty milliseconds, because the reason
      // names the limit through `formatDuration` and anything under a second
      // renders `0s`.
      timeout: const Duration(seconds: 1),
    );

    final verdict = await runner.run(
      label: 'Integration tests',
      logName: 'integration',
      executable: 'flutter',
      arguments: const ['test'],
    );

    expect(
      verdict.isFailure,
      isTrue,
      reason: 'a suite that produced no result fails the run',
    );
    expect(
      verdict.isSkipped,
      isTrue,
      reason: 'and prints as a skip, because there is no result to print',
    );
    expect(verdict.reason, contains('timed out after 1s'));
    expect(verdict.logFile, isNotNull);
    expect(verdict.logFile!.existsSync(), isTrue);
    expect(verdict.duration, greaterThan(Duration.zero));
    expect(starter.started.first.killedWith, isNotNull);
    expect(await terminalText(), contains('timed out'));
  });

  test('the kill walks the tree deepest first', () async {
    final killed = <int>[];
    final starter = RecordingProcessStarter(
      (call) => call.executable == 'pgrep'
          ? switch (call.arguments.last) {
              '90001' => scriptedProcess(stdout: const ['5100']),
              '5100' => scriptedProcess(stdout: const ['5200']),
              _ => scriptedProcess(exitCode: 1),
            }
          : _neverExits(),
    );
    final runner = SuiteRunner(
      starter: starter.call,
      log: log,
      terminal: terminal,
      timeout: const Duration(milliseconds: 50),
      killPid: (pid) {
        killed.add(pid);
        return true;
      },
    );

    await runner.run(
      label: 'Android native',
      logName: 'android',
      executable: 'gradlew',
      arguments: const [':app:testDebugUnitTest'],
    );

    expect(
      killed,
      [5200, 5100],
      reason:
          'a grandchild signalled last inherits init and keeps the '
          'device, the daemon or the simulator busy',
    );
    expect(starter.started.first.killedWith, ProcessSignal.sigterm);
  });

  test('a child that exits inside its deadline is untouched', () async {
    final killed = <int>[];
    final starter = RecordingProcessStarter(
      (call) => scriptedProcess(stdout: const ['All tests passed!']),
    );
    final runner = SuiteRunner(
      starter: starter.call,
      log: log,
      terminal: terminal,
      timeout: const Duration(seconds: 30),
      killPid: (pid) {
        killed.add(pid);
        return true;
      },
    );

    final verdict = await runner.run(
      label: 'Unit / widget tests',
      logName: 'unit',
      executable: 'flutter',
      arguments: const ['test'],
    );

    expect(verdict.isFailure, isFalse);
    expect(verdict.isSkipped, isFalse);
    expect(killed, isEmpty);
    expect(starter.started.single.killedWith, isNull);
  });
}
