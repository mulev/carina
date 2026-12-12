import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:carina_cli/src/testing/parallel_dispatch.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

RunLog _runLog() {
  final root = Directory.systemTemp.createTempSync('carina_dispatch_');
  addTearDown(() => root.deleteSync(recursive: true));
  return RunLog.create(appRoot: root.path, kind: 'integration');
}

File _branchFile(RunLog log, String platform) =>
    File(p.join(log.directory.path, '${platform}_summary.log'));

/// One passing target's verdict, named for the branch that ran it.
List<SuiteVerdict> _passed(String label) => [SuiteVerdict.passed(label)];

void main() {
  test('both branches are in flight at once', () async {
    final log = _runLog();
    final android = Completer<List<SuiteVerdict>>();
    final started = <String>[];

    final dispatched = dispatchBranches([
      (
        platform: 'android',
        run: (RunLog sink) {
          started.add('android');
          return android.future;
        },
      ),
      (
        platform: 'ios',
        run: (RunLog sink) async {
          started.add('ios');
          return _passed('ios');
        },
      ),
    ], log);

    await Future<void>.delayed(Duration.zero);
    // iOS started while Android is still pending: a serialized implementation
    // cannot produce this.
    expect(started, ['android', 'ios']);
    expect(android.isCompleted, isFalse);

    android.complete(_passed('android'));
    expect(
      [for (final verdict in await dispatched) verdict.label],
      ['android', 'ios'],
      reason: 'branch order, not completion order',
    );
  });

  test(
    'a failing branch neither masks nor short-circuits its sibling',
    () async {
      final log = _runLog();
      var iosCompleted = false;

      final verdicts = await dispatchBranches([
        (
          platform: 'android',
          run: (RunLog sink) async => [
            SuiteVerdict.failed('android', exitCode: 1),
          ],
        ),
        (
          platform: 'ios',
          run: (RunLog sink) async {
            await Future<void>.delayed(const Duration(milliseconds: 5));
            iosCompleted = true;
            return _passed('ios');
          },
        ),
      ], log);

      expect(verdicts.any((verdict) => verdict.isFailure), isTrue);
      expect(iosCompleted, isTrue);
      await log.summary.flush();
      expect(
        File(p.join(log.directory.path, 'summary.log')).readAsStringSync(),
        contains('android suite failed'),
      );
    },
  );

  test(
    'a branch that throws comes back as a branch that did not run',
    () async {
      final log = _runLog();
      var iosCompleted = false;

      final verdicts = await dispatchBranches([
        (
          platform: 'android',
          run: (RunLog sink) async => throw StateError('no'),
        ),
        (
          platform: 'ios',
          run: (RunLog sink) async {
            iosCompleted = true;
            return _passed('ios');
          },
        ),
      ], log);

      expect(verdicts.first.isFailure, isTrue);
      expect(
        verdicts.first.isSkipped,
        isTrue,
        reason: 'a crashed branch is a failure that produced no result',
      );
      expect(verdicts.first.reason, contains('no'));
      expect(iosCompleted, isTrue);
      expect(_branchFile(log, 'android').readAsStringSync(), contains('no'));
    },
  );

  test('every branch sink exists before any branch starts', () async {
    final log = _runLog();
    var iosExisted = false;

    await dispatchBranches([
      (
        platform: 'android',
        run: (RunLog sink) async {
          // The merge keys on creation order, so the second branch's file is
          // already there when the first one begins.
          iosExisted = _branchFile(log, 'ios').existsSync();
          return _passed('android');
        },
      ),
      (platform: 'ios', run: (RunLog sink) async => _passed('ios')),
    ], log);

    expect(iosExisted, isTrue);
    expect(_branchFile(log, 'android').existsSync(), isTrue);
  });

  test('a branch writes to its own sink and not to its sibling\'s', () async {
    final log = _runLog();

    await dispatchBranches([
      (
        platform: 'android',
        run: (RunLog sink) async {
          sink.summary.writeln('Android — Phase 1');
          await sink.summary.flush();
          return _passed('android');
        },
      ),
      (
        platform: 'ios',
        run: (RunLog sink) async {
          sink.summary.writeln('iOS — Phase 1');
          await sink.summary.flush();
          return _passed('ios');
        },
      ),
    ], log);

    expect(
      _branchFile(log, 'android').readAsStringSync(),
      allOf(contains('Android — Phase 1'), isNot(contains('iOS —'))),
    );
    expect(
      _branchFile(log, 'ios').readAsStringSync(),
      allOf(contains('iOS — Phase 1'), isNot(contains('Android —'))),
    );
  });
}
