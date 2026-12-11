import 'dart:io';

import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:carina_cli/src/testing/suite_selection.dart';
import 'package:carina_cli/src/testing/suite_summary.dart';
import 'package:test/test.dart';

List<String> summaryOf(
  List<SuiteVerdict> verdicts, {
  Duration wall = const Duration(seconds: 90),
}) => summaryLines(verdicts, wall: wall, logDir: '/tmp/run_1');

String rowFor(List<String> lines, String label) =>
    lines.firstWhere((line) => line.contains(label));

void main() {
  final unit = SuiteVerdict.passed(
    TestSuiteId.unit.label,
    duration: const Duration(seconds: 12),
    logFile: File('/tmp/run_1/unit.log'),
  );
  final native = SuiteVerdict.failed(
    TestSuiteId.native.label,
    exitCode: 1,
    duration: const Duration(seconds: 75),
    logFile: File('/tmp/run_1/android.log'),
  );
  final skipped = SuiteVerdict.skipped(TestSuiteId.integration.label, '--skip');

  test('one row per verdict, in order, skips included', () {
    final lines = summaryOf([unit, native, skipped]);

    final rows = lines.where((line) => line.contains('  ')).toList();
    expect(rowFor(lines, TestSuiteId.unit.label), contains('PASS'));
    expect(rowFor(lines, TestSuiteId.native.label), contains('FAIL'));
    expect(rowFor(lines, TestSuiteId.integration.label), contains('SKIP'));
    expect(
      rows.indexOf(rowFor(lines, TestSuiteId.unit.label)),
      lessThan(rows.indexOf(rowFor(lines, TestSuiteId.native.label))),
    );
  });

  test('a pass row carries the label and the duration', () {
    final row = rowFor(summaryOf([unit]), TestSuiteId.unit.label);

    expect(row, contains('12s'));
  });

  test('a fail row also carries the log file', () {
    final row = rowFor(summaryOf([native]), TestSuiteId.native.label);

    expect(row, contains('1m 15s'));
    expect(row, contains('/tmp/run_1/android.log'));
  });

  test('a fail row with no log file of its own ends at the duration', () {
    // The native and integration suites merge their own per-branch rows and
    // report an exit code, so their verdict names no single file — the row
    // must not trail an empty column where a path would go.
    final row = rowFor(
      summaryOf([
        SuiteVerdict.failed(
          TestSuiteId.integration.label,
          exitCode: 1,
          duration: const Duration(seconds: 8),
        ),
      ]),
      TestSuiteId.integration.label,
    );

    expect(row, endsWith('8s'));
  });

  test('a skip row carries the reason instead of a duration', () {
    final row = rowFor(summaryOf([skipped]), TestSuiteId.integration.label);

    expect(row, contains('--skip'));
    expect(row, isNot(contains('0s')));
  });

  test('a suite that could not run renders as FAIL, not as SKIP', () {
    final blocked = SuiteVerdict.notRun(
      TestSuiteId.native.label,
      'no usable JDK 17+',
    );

    final row = rowFor(summaryOf([blocked]), TestSuiteId.native.label);

    expect(row, contains('FAIL'));
    expect(row, isNot(contains('SKIP')));
    expect(row, contains('no usable JDK 17+'));
  });

  test('the wall clock and the log directory are reported', () {
    final lines = summaryOf([unit], wall: const Duration(seconds: 125));

    expect(lines.any((line) => line.contains('2m 5s')), isTrue);
    expect(lines.any((line) => line.contains('/tmp/run_1/')), isTrue);
  });

  test('the wall clock drops the minutes under a minute', () {
    final lines = summaryOf([unit], wall: const Duration(seconds: 47));

    expect(lines.any((line) => line.endsWith('47s')), isTrue);
  });

  test('the verdict is the last line and survives the ledger filter', () {
    // `carina/validate:205-209` strips ANSI, keeps the last line with a word
    // character, and cuts it at 120 columns — so the verdict has to carry the
    // outcome on its own, last, and inside that width.
    final lines = summaryOf([
      SuiteVerdict.passed(TestSuiteId.unit.label),
      SuiteVerdict.passed(TestSuiteId.native.label),
      SuiteVerdict.passed(TestSuiteId.integration.label),
    ]);

    final verdict = lines.last;
    expect(verdict, matches(RegExp('[A-Za-z0-9]')));
    expect(verdict.length, lessThanOrEqualTo(120));
    expect(verdict, contains('ALL RUN SUITES PASSED'));
    for (final id in TestSuiteId.values) {
      expect(verdict, contains(id.label));
    }
  });

  test('a run where every suite was skipped says so, not "all passed"', () {
    // `carina test all --integration-only --skip-android --skip-ios` reaches
    // here with three skips: the all-excluded guard in all_command.dart does
    // not fire, because only two of the three *selection* flags were used.
    // The verdict line is the only evidence the ledger keeps, and
    // `ALL RUN SUITES PASSED: ` naming nothing is the last surviving form of
    // the defect carina-jri was filed for.
    final lines = summaryOf([
      SuiteVerdict.skipped(TestSuiteId.unit.label, '--integration-only'),
      SuiteVerdict.skipped(TestSuiteId.native.label, '--integration-only'),
      SuiteVerdict.skipped(
        TestSuiteId.integration.label,
        'Android: --skip-android; iOS: --skip-ios',
      ),
    ]);

    expect(lines.last, isNot(contains('ALL RUN SUITES PASSED')));
    expect(lines.last, contains('NO SUITE RAN'));
  });

  test('the verdict names every suite that failed', () {
    final lines = summaryOf([unit, native, skipped]);

    expect(lines.last, contains('SUITES FAILED'));
    expect(lines.last, contains(TestSuiteId.native.label));
    expect(lines.last, isNot(contains(TestSuiteId.unit.label)));
  });

  test('a skipped suite is not named as one that ran', () {
    final lines = summaryOf([unit, skipped]);

    expect(lines.last, contains('ALL RUN SUITES PASSED'));
    expect(lines.last, contains(TestSuiteId.unit.label));
    expect(lines.last, isNot(contains(TestSuiteId.integration.label)));
  });
}
