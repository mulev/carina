import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/proc/suite_runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';

/// The filter fablum runs its suites through (`run_all_tests.sh:63`).
final _noise = RegExp(r'^(🐛|💡|⚠|\[\[|onPageChanged:)');

RunLog _runLog() {
  final workspace = Directory.systemTemp.createTempSync('carina_suite_');
  addTearDown(() => workspace.deleteSync(recursive: true));
  return RunLog.create(
    appRoot: workspace.path,
    kind: 'all',
    now: DateTime(2026, 11, 6),
    processId: 7,
  );
}

void main() {
  late RecordingProcessStarter starter;
  late RunLog log;
  late File terminalFile;
  late IOSink terminal;

  setUp(() {
    starter = RecordingProcessStarter();
    log = _runLog();
    terminalFile = File(p.join(log.directory.path, 'terminal.txt'));
    terminal = terminalFile.openWrite();
  });

  Future<String> terminalText() async {
    await terminal.flush();
    return terminalFile.readAsStringSync();
  }

  Future<String> summaryText({String name = 'summary'}) async {
    await log.summary.flush();
    return File(p.join(log.directory.path, '$name.log')).readAsStringSync();
  }

  SuiteRunner runnerOn([RunLog? target]) => SuiteRunner(
    starter: starter.call,
    log: target ?? log,
    terminal: terminal,
  );

  test(
    'a tool that cannot be started is notRun, not a thrown exception',
    () async {
      // `toolPath` falls back to the bare name, so a dangling .fvm link or a CI
      // image without flutter on PATH reaches here. Throwing left the log sink
      // open and skipped the caller's device cleanup — which runs *after* the
      // app state was already wiped — and killed the command with a stack
      // trace instead of exit 1.
      starter = RecordingProcessStarter(
        (call) => throw ProcessException('flutter', const [], 'not found', 2),
      );

      final verdict = await runnerOn().run(
        label: 'Unit tests',
        logName: 'unit',
        executable: 'flutter',
        arguments: const ['test'],
      );

      expect(verdict.isFailure, isTrue);
      expect(verdict.reason, contains('not found'));
      // The sink was closed, so the file exists and is readable.
      expect(File(p.join(log.directory.path, 'unit.log')).existsSync(), isTrue);
    },
  );

  test('the log file keeps every line, the terminal only the signal', () async {
    starter = RecordingProcessStarter(
      (call) => scriptedProcess(
        stdout: ['🐛 a debug line', '00:01 +4: All tests passed!'],
        stderr: ['onPageChanged: 3'],
      ),
    );

    await runnerOn().run(
      label: 'Unit tests',
      logName: 'unit',
      executable: 'flutter',
      arguments: ['test'],
      noise: _noise,
    );

    final file = log.fileFor('unit').readAsStringSync();
    expect(file, contains('🐛 a debug line'));
    expect(file, contains('onPageChanged: 3'));
    expect(file, contains('All tests passed!'));
    final shown = await terminalText();
    expect(shown, contains('All tests passed!'));
    expect(shown, isNot(contains('🐛 a debug line')));
    expect(shown, isNot(contains('onPageChanged: 3')));
  });

  test(
    'no filter is fablum --verbose: every line reaches the terminal',
    () async {
      starter = RecordingProcessStarter(
        (call) => scriptedProcess(stdout: ['🐛 a debug line', 'done']),
      );

      await runnerOn().run(
        label: 'Unit tests',
        logName: 'unit',
        executable: 'flutter',
        arguments: ['test'],
      );

      expect(await terminalText(), contains('🐛 a debug line'));
    },
  );

  test('a tag prefixes the streamed lines and the verdict', () async {
    starter = RecordingProcessStarter(
      (call) => scriptedProcess(stdout: ['building']),
    );

    await runnerOn().run(
      label: 'Android integration',
      logName: 'android',
      executable: 'flutter',
      arguments: ['test'],
      tag: '[android] ',
    );

    final shown = await terminalText();
    expect(shown, contains('[android] building'));
    expect(shown, contains('[android] ✔ Android integration passed in'));
  });

  test('a clean exit is a pass, and the verdict reaches the summary', () async {
    starter = RecordingProcessStarter(
      (call) => scriptedProcess(stdout: ['ok']),
    );

    final verdict = await runnerOn().run(
      label: 'Unit tests',
      logName: 'unit',
      executable: 'flutter',
      arguments: ['test', '--no-pub'],
    );

    expect(verdict.isFailure, isFalse);
    expect(verdict.exitCode, 0);
    expect(verdict.logFile!.path, log.fileFor('unit').path);
    expect(verdict.duration, greaterThanOrEqualTo(Duration.zero));
    final summary = await summaryText();
    expect(summary, contains('▶  Unit tests'));
    expect(summary, contains(r'$ flutter test --no-pub'));
    expect(summary, contains('✔ Unit tests passed in'));
  });

  test('the verdict is the exit code, never the output', () async {
    starter = RecordingProcessStarter(
      (call) => scriptedProcess(stdout: ['All tests passed!'], exitCode: 1),
    );

    final verdict = await runnerOn().run(
      label: 'Unit tests',
      logName: 'unit',
      executable: 'flutter',
      arguments: ['test'],
    );

    expect(
      verdict.isFailure,
      isTrue,
      reason:
          'fablum parses no output either — a suite that prints success '
          'and exits 1 failed',
    );
    expect(verdict.exitCode, 1);
    expect(await summaryText(), contains('✘ Unit tests FAILED (exit 1) in'));
  });

  test(
    'a failure dumps the last 40 lines, the log keeps all of them',
    () async {
      final lines = [
        for (var i = 1; i <= 100; i++) 'line-${i.toString().padLeft(3, '0')}',
      ];
      starter = RecordingProcessStarter(
        (call) => scriptedProcess(stdout: lines, exitCode: 2),
      );

      await runnerOn().run(
        label: 'Android native',
        logName: 'android',
        executable: 'gradlew',
        arguments: ['test'],
      );

      final summary = await summaryText();
      expect(summary, contains('Last 40 lines of '));
      expect(summary, contains('line-061'));
      expect(summary, isNot(contains('line-060')));
      expect(
        log.fileFor('android').readAsLinesSync(),
        hasLength(100),
        reason:
            'the log file holds everything either way; the tail is the part '
            'that fits a terminal',
      );
    },
  );

  test('a short failure dumps only what it printed', () async {
    starter = RecordingProcessStarter(
      (call) => scriptedProcess(stdout: ['one', 'two', 'three'], exitCode: 1),
    );

    await runnerOn().run(
      label: 'Unit tests',
      logName: 'unit',
      executable: 'flutter',
      arguments: ['test'],
    );

    expect(await summaryText(), contains('Last 3 lines of '));
  });

  test('a branch writes its verdict to its own summary', () async {
    starter = RecordingProcessStarter(
      (call) => scriptedProcess(stdout: ['ok']),
    );

    final ios = log.branch('ios');
    await runnerOn(ios).run(
      label: 'iOS integration',
      logName: 'ios',
      executable: 'flutter',
      arguments: ['test'],
      tag: '[ios] ',
    );
    await ios.summary.flush();

    expect(
      await summaryText(name: 'ios_summary'),
      contains('[ios] ✔ iOS integration passed in'),
    );
    expect(await summaryText(), isEmpty);
  });

  test('two suites dispatched together are both live at once', () async {
    final android = Completer<int>();
    final ios = Completer<int>();
    starter = RecordingProcessStarter(
      (call) => (
        stdout: const [],
        stderr: const [],
        exitCode: call.arguments.contains('AND1') ? android.future : ios.future,
      ),
    );
    final runner = runnerOn();

    final runs = [
      runner.run(
        label: 'Android integration',
        logName: 'android',
        executable: 'flutter',
        arguments: ['test', '-d', 'AND1'],
      ),
      runner.run(
        label: 'iOS integration',
        logName: 'ios',
        executable: 'flutter',
        arguments: ['test', '-d', 'IOS1'],
      ),
    ];

    expect(starter.argv, hasLength(2));
    expect(android.isCompleted, isFalse);
    expect(
      ios.isCompleted,
      isFalse,
      reason:
          'two children alive at once, proved without sleeping — the '
          'exact replacement for selftest assertion 9',
    );

    android.complete(0);
    ios.complete(0);
    await Future.wait(runs);
  });
}
