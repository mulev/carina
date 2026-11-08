import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/proc/process_host.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';

ScriptedProcess _runsUntil(Future<int> exitCode) =>
    (stdout: const [], stderr: const [], exitCode: exitCode);

ProcessHost _host(
  RecordingProcessStarter starter, {
  StreamController<ProcessSignal>? interrupts,
  List<int>? killed,
}) {
  final host = ProcessHost(
    start: starter.call,
    killPid: (pid) {
      killed?.add(pid);
      return true;
    },
    interrupts: (interrupts ?? StreamController<ProcessSignal>()).stream,
  );
  addTearDown(host.dispose);
  return host;
}

void main() {
  test('a start is passed through exactly as it was asked for', () async {
    final starter = RecordingProcessStarter();
    final host = _host(starter);

    await host.start(
      'flutter',
      ['test', '--no-pub'],
      workingDirectory: '/app',
      environment: const {'CARINA': '1'},
    );

    expect(starter.calls.single.executable, 'flutter');
    expect(starter.calls.single.arguments, ['test', '--no-pub']);
    expect(starter.calls.single.workingDirectory, '/app');
    expect(starter.calls.single.environment, {'CARINA': '1'});
  });

  test('a live child is tracked and a finished one is dropped', () async {
    final exits = Completer<int>();
    final starter = RecordingProcessStarter((call) => _runsUntil(exits.future));
    final host = _host(starter);

    final child = await host.start('flutter', ['test']);

    expect(host.live, [child]);

    exits.complete(0);
    await child.exitCode;
    await Future<void>.delayed(Duration.zero);

    expect(
      host.live,
      isEmpty,
      reason:
          'signalling a pid the runner no longer owns hits whatever the host '
          'assigned to it in the meantime',
    );
  });

  test('descendants come back deepest first', () async {
    final starter = RecordingProcessStarter(
      (call) => switch (call.arguments.last) {
        '100' => scriptedProcess(stdout: ['200']),
        '200' => scriptedProcess(stdout: ['300', '301']),
        _ => scriptedProcess(exitCode: 1),
      },
    );

    expect(await descendantsDeepestFirst(100, starter.call), [300, 301, 200]);
    expect(starter.argv.first, 'pgrep -P 100');
  });

  test('a pid with no children answers with nothing to signal', () async {
    final starter = RecordingProcessStarter(
      (call) => scriptedProcess(exitCode: 1),
    );

    expect(await descendantsDeepestFirst(100, starter.call), isEmpty);
  });

  test('terminateAll reaps each tree leaf first, then its child', () async {
    final killed = <int>[];
    final starter = RecordingProcessStarter(
      (call) => call.executable == 'pgrep'
          ? switch (call.arguments.last) {
              '90001' => scriptedProcess(stdout: ['5100']),
              '5100' => scriptedProcess(stdout: ['5200']),
              _ => scriptedProcess(exitCode: 1),
            }
          : _runsUntil(Completer<int>().future),
    );
    final host = _host(starter, killed: killed);
    await host.start('flutter', ['test']);

    await host.terminateAll();

    expect(killed, [5200, 5100]);
    expect(starter.started.first.killedWith, ProcessSignal.sigterm);
    expect(host.live, isEmpty);
  });

  test('an interrupt terminates the children and resolves to 130', () async {
    final interrupts = StreamController<ProcessSignal>();
    final starter = RecordingProcessStarter(
      (call) => call.executable == 'pgrep'
          ? scriptedProcess(exitCode: 1)
          : _runsUntil(Completer<int>().future),
    );
    final host = _host(starter, interrupts: interrupts);
    await host.start('flutter', ['test']);

    interrupts.add(ProcessSignal.sigint);

    expect(
      await host.interrupted,
      130,
      reason: 'POSIX 128 + SIGINT; carina already spends 2 on "misconfigured"',
    );
    expect(starter.started.first.killedWith, ProcessSignal.sigterm);
  });

  test('a second interrupt is absorbed, not thrown', () async {
    final interrupts = StreamController<ProcessSignal>();
    final starter = RecordingProcessStarter(
      (call) => scriptedProcess(exitCode: 1),
    );
    final host = _host(starter, interrupts: interrupts);

    interrupts
      ..add(ProcessSignal.sigint)
      ..add(ProcessSignal.sigterm);
    await Future<void>.delayed(Duration.zero);

    expect(await host.interrupted, 130);
  });

  group('withProcessHost', () {
    test('returns what the body returned', () async {
      final starter = RecordingProcessStarter();

      final code = await withProcessHost(starter: starter.call, (
        start,
        _,
      ) async {
        await start('flutter', ['test']);
        return 7;
      });

      expect(code, 7);
      expect(starter.calls.single.arguments, ['test']);
    });

    test("an interrupt wins with 130 and kills the body's child", () async {
      final interrupts = StreamController<ProcessSignal>();
      addTearDown(interrupts.close);
      final starter = RecordingProcessStarter(
        (call) => call.executable == 'pgrep'
            ? scriptedProcess(exitCode: 1)
            : _runsUntil(Completer<int>().future),
      );

      final code = withProcessHost(
        starter: starter.call,
        interrupts: interrupts.stream,
        (start, _) async {
          final child = await start('flutter', ['test']);
          return child.exitCode;
        },
      );
      while (starter.started.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      interrupts.add(ProcessSignal.sigint);

      expect(await code, 130);
      expect(starter.started.first.killedWith, ProcessSignal.sigterm);
    });

    test('the signal subscription is cancelled on the way out', () async {
      var cancelled = false;
      final interrupts = StreamController<ProcessSignal>()
        ..onCancel = () => cancelled = true;

      await withProcessHost(
        starter: RecordingProcessStarter().call,
        interrupts: interrupts.stream,
        (start, _) async => 0,
      );

      expect(
        cancelled,
        isTrue,
        reason:
            'a listened ProcessSignal stream keeps the VM alive, so a '
            'command that simply returns would never exit',
      );
    });
  });

  test('capture drains both streams and reports the exit code', () async {
    final starter = RecordingProcessStarter(
      (call) => scriptedProcess(
        stdout: ['device-1'],
        stderr: ['a warning nobody reads'],
        exitCode: 3,
      ),
    );

    final result = await capture(starter.call, 'flutter', ['devices']);

    expect(result.exitCode, 3);
    expect(result.stdout, 'device-1\n');
    expect(
      result.stderr,
      'a warning nobody reads\n',
      reason:
          'a child writing more than a pipe buffer to stderr blocks forever '
          'if only stdout is read',
    );
  });

  test('a tool that is not installed is a result, never a throw', () async {
    final starter = RecordingProcessStarter(
      (call) => throw ProcessException(
        'xcrun',
        call.arguments,
        'No such file or directory',
        2,
      ),
    );

    final result = await capture(starter.call, 'xcrun', ['simctl', 'list']);

    expect(result.exitCode, 2);
    expect(result.stderr, 'No such file or directory');
    expect(result.stdout, isEmpty);
    expect(starter.argv, ['xcrun simctl list']);
  });

  test('an absent tool the platform gave no errno for still fails', () async {
    final starter = RecordingProcessStarter(
      (call) => throw const ProcessException('emulator', [], 'not found'),
    );

    final result = await capture(starter.call, 'emulator', []);

    expect(
      result.exitCode,
      isNot(0),
      reason: 'exit 0 for a tool that never ran reads as "the probe is fine"',
    );
  });

  test('capture passes the working directory and environment on', () async {
    final starter = RecordingProcessStarter();

    await capture(
      starter.call,
      'git',
      ['ls-files'],
      workingDirectory: '/app',
      environment: const {'LANG': 'C'},
    );

    expect(starter.calls.single.workingDirectory, '/app');
    expect(starter.calls.single.environment, {'LANG': 'C'});
  });

  test('a probe that never answers is killed, not waited out', () async {
    // Every command opens with `flutter devices --machine` through here, and
    // an orphaned flutter_tester from an earlier run makes that hang — the
    // shell reaped those on exit, carina does not, and this epic measured one
    // alive 34 minutes. Every suite deadline is downstream of a probe, so
    // without this the hang happens before anything can time it out.
    final wedged = Completer<int>();
    addTearDown(() {
      if (!wedged.isCompleted) wedged.complete(0);
    });
    final starter = RecordingProcessStarter(
      (call) => call.executable == 'flutter'
          ? (
              stdout: const <String>[],
              stderr: const <String>[],
              exitCode: wedged.future,
            )
          : scriptedProcess(),
    );

    final result = await capture(starter.call, 'flutter', const [
      'devices',
      '--machine',
    ], timeout: const Duration(milliseconds: 50));

    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('did not answer'));
    expect(starter.started.first.killedWith, isNotNull);
  });
}
