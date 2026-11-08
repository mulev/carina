import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:carina_cli/src/testing/orchestrator.dart';
import 'package:carina_cli/src/testing/suite_selection.dart';
import 'package:test/test.dart';

/// Tracks which fake suite bodies overlap, so "serial" is proved rather than
/// assumed: every body asserts nothing else is in flight while it runs.
class _Overlap {
  final List<TestSuiteId> order = [];
  int _live = 0;

  Future<SuiteVerdict> Function() body(
    TestSuiteId id, {
    SuiteVerdict? verdict,
  }) => () async {
    expect(_live, 0, reason: '${id.name} overlapped another suite');
    _live++;
    order.add(id);
    // Two yields, so an overlapping dispatch would have started by now.
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    _live--;
    return verdict ?? SuiteVerdict.passed(id.label);
  };
}

SuiteDispatch dispatch(
  TestSuiteId id, {
  required Future<SuiteVerdict> Function() run,
  bool skipped = false,
}) => (id: id, skipped: skipped, run: run);

Future<SuiteVerdict> _never() async => fail('a skipped suite was dispatched');

void main() {
  test('suites run one after another, in the order given', () async {
    final overlap = _Overlap();
    final lines = <String>[];

    final verdicts = await runSuites(
      [
        for (final id in TestSuiteId.values)
          dispatch(id, run: overlap.body(id)),
      ],
      failFast: false,
      log: lines.add,
    );

    expect(overlap.order, TestSuiteId.values);
    expect(verdicts.map((verdict) => verdict.label), [
      for (final id in TestSuiteId.values) id.label,
    ]);
    expect(exitCodeFor(verdicts), 0);
    expect(lines, isEmpty);
  });

  test(
    'an interrupt stops the run instead of dispatching the next suite',
    () async {
      // Dart has no cancellation: an interrupt kills the current child and
      // completes the exit code, but the loop that dispatched it carries on and
      // spawns the next suite's children — on a host whose signal subscription
      // is already cancelled, so the second Ctrl-C orphans them. The shell
      // stopped on the first one (`trap 'kill_children; exit 2' INT TERM`).
      final overlap = _Overlap();
      final lines = <String>[];
      var interrupted = false;

      final verdicts = await runSuites(
        [
          dispatch(
            TestSuiteId.unit,
            run: () async {
              interrupted = true;
              return SuiteVerdict.failed(TestSuiteId.unit.label, exitCode: 130);
            },
          ),
          dispatch(TestSuiteId.native, run: overlap.body(TestSuiteId.native)),
          dispatch(
            TestSuiteId.integration,
            run: overlap.body(TestSuiteId.integration),
          ),
        ],
        failFast: false,
        stopped: () => interrupted,
        log: lines.add,
      );

      expect(overlap.order, isEmpty, reason: 'a suite ran after the interrupt');
      expect(verdicts, hasLength(3));
      expect(verdicts.skip(1).every((verdict) => verdict.isSkipped), isTrue);
      expect(lines.join('\n'), contains('interrupted'));
    },
  );

  test('a failing suite does not stop the ones after it', () async {
    final overlap = _Overlap();

    final verdicts = await runSuites(
      [
        dispatch(
          TestSuiteId.unit,
          run: overlap.body(
            TestSuiteId.unit,
            verdict: SuiteVerdict.failed(TestSuiteId.unit.label, exitCode: 1),
          ),
        ),
        dispatch(TestSuiteId.native, run: overlap.body(TestSuiteId.native)),
        dispatch(
          TestSuiteId.integration,
          run: overlap.body(TestSuiteId.integration),
        ),
      ],
      failFast: false,
      log: (_) {},
    );

    expect(overlap.order, TestSuiteId.values);
    expect(exitCodeFor(verdicts), 1);
  });

  test('--fail-fast stops dispatch and marks the rest skipped', () async {
    final overlap = _Overlap();
    final lines = <String>[];

    final verdicts = await runSuites(
      [
        dispatch(
          TestSuiteId.unit,
          run: overlap.body(
            TestSuiteId.unit,
            verdict: SuiteVerdict.failed(TestSuiteId.unit.label, exitCode: 1),
          ),
        ),
        dispatch(TestSuiteId.native, run: _never),
        dispatch(TestSuiteId.integration, run: _never),
      ],
      failFast: true,
      log: lines.add,
    );

    expect(overlap.order, [TestSuiteId.unit]);
    expect(verdicts, hasLength(3));
    expect(verdicts[1].isSkipped, isTrue);
    expect(verdicts[1].reason, 'fail-fast');
    expect(verdicts[2].reason, 'fail-fast');
    expect(exitCodeFor(verdicts), 1);
    expect(lines, hasLength(2));
    expect(lines.first, contains('fail-fast'));
  });

  test('a flag-skipped suite is never dispatched', () async {
    final lines = <String>[];

    final verdicts = await runSuites(
      [dispatch(TestSuiteId.native, skipped: true, run: _never)],
      failFast: false,
      log: lines.add,
    );

    expect(verdicts.single.isSkipped, isTrue);
    expect(verdicts.single.isFailure, isFalse);
    expect(verdicts.single.reason, '--skip');
    expect(lines.single, contains(TestSuiteId.native.label));
    expect(exitCodeFor(verdicts), 0);
  });

  test('a suite that could not run fails and trips fail-fast', () async {
    final overlap = _Overlap();

    final verdicts = await runSuites(
      [
        dispatch(
          TestSuiteId.unit,
          run: overlap.body(
            TestSuiteId.unit,
            verdict: SuiteVerdict.notRun(TestSuiteId.unit.label, 'no JDK'),
          ),
        ),
        dispatch(TestSuiteId.native, run: _never),
        dispatch(TestSuiteId.integration, run: _never),
      ],
      failFast: true,
      log: (_) {},
    );

    expect(overlap.order, [TestSuiteId.unit]);
    expect(exitCodeFor(verdicts), 1);
  });

  test('a skipped verdict never turns the run red', () {
    expect(
      exitCodeFor([
        SuiteVerdict.passed(TestSuiteId.unit.label),
        SuiteVerdict.skipped(TestSuiteId.native.label, '--skip'),
      ]),
      0,
    );
    expect(
      exitCodeFor([
        SuiteVerdict.passed(TestSuiteId.unit.label),
        SuiteVerdict.notRun(TestSuiteId.native.label, 'no JDK'),
      ]),
      1,
    );
  });
}
