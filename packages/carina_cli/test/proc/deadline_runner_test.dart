import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/proc/deadline_runner.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';

void main() {
  test('passes a child that finishes through untouched', () async {
    final starter = RecordingProcessStarter(
      (call) => scriptedProcess(stdout: ['done'], exitCode: 0),
    );

    final run = deadlineRunner(
      starter: starter.call,
      timeout: const Duration(seconds: 5),
    );
    final result = await run('flutter', ['drive']);

    expect(result.exitCode, 0);
    expect(result.stdout, contains('done'));
    expect(starter.argv, ['flutter drive']);
  });

  test('an absent tool is a non-zero exit, never a throw', () async {
    final starter = RecordingProcessStarter(
      (call) => throw ProcessException('flutter', const [], 'not found', 2),
    );

    final run = deadlineRunner(starter: starter.call);
    final result = await run('flutter', ['drive']);

    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('not found'));
  });

  test('a child that outlives the deadline is killed and reported', () async {
    // The defect this exists for: `carina shots` spawned through
    // `Process.run`, which has no deadline, so a wedged capture ran until a
    // human noticed hours later, and left an orphan behind when it died.
    final killed = <int>[];
    final wedged = Completer<int>();
    addTearDown(() {
      if (!wedged.isCompleted) wedged.complete(0);
    });
    final starter = RecordingProcessStarter(
      // Only the capture wedges. `killTree` probes for descendants through
      // the same seam, and a probe that never answers hangs the kill instead
      // of the child.
      (call) => call.executable == 'flutter'
          ? (
              stdout: const <String>[],
              stderr: const <String>[],
              exitCode: wedged.future,
            )
          : scriptedProcess(),
    );

    final run = deadlineRunner(
      starter: starter.call,
      timeout: const Duration(milliseconds: 50),
      killPid: (pid) {
        killed.add(pid);
        return true;
      },
    );
    final result = await run('flutter', ['drive']);

    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('timed out'));
    expect(result.stderr, contains('50ms'));
    // No descendants in this scenario, so the kill lands on the child
    // itself; `killed` carries descendants only.
    expect(starter.started.first.killedWith, isNotNull);
    expect(killed, isEmpty);
  });
}
