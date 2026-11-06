import 'dart:io';

import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:test/test.dart';

void main() {
  test('a suite that ran and passed is neither a failure nor a skip', () {
    const verdict = SuiteVerdict.passed(
      'Unit tests',
      duration: Duration(seconds: 127),
    );

    expect(verdict.isFailure, isFalse);
    expect(verdict.isSkipped, isFalse);
    expect(verdict.exitCode, 0);
    expect(verdict.message, '✔ Unit tests passed in 2m 7s');
  });

  test('a suite that ran and failed carries its exit code into the line', () {
    const verdict = SuiteVerdict.failed(
      'Android native',
      exitCode: 3,
      duration: Duration(seconds: 47),
    );

    expect(verdict.isFailure, isTrue);
    expect(verdict.isSkipped, isFalse);
    expect(verdict.message, '✘ Android native FAILED (exit 3) in 47s');
  });

  test('a skip the caller asked for leaves the run green', () {
    const verdict = SuiteVerdict.skipped('iOS integration', '--skip-ios');

    expect(verdict.isFailure, isFalse);
    expect(verdict.isSkipped, isTrue);
    expect(verdict.exitCode, 0);
    expect(verdict.message, '‣ iOS integration — skipped (--skip-ios)');
  });

  test('a suite the environment refused reads as a skip and as a failure', () {
    const verdict = SuiteVerdict.notRun(
      'iOS integration',
      'no simulator is booted',
    );

    expect(
      verdict.isSkipped,
      isTrue,
      reason: 'a summary table prints it as a skip — it produced no result',
    );
    expect(
      verdict.isFailure,
      isTrue,
      reason:
          'and the run still fails: the suite was asked for and did not run. '
          'Collapsing the two reads is how a green run hides an unrun suite',
    );
    expect(verdict.exitCode, 1);
    expect(
      verdict.message,
      'NOT RUN — no simulator is booted iOS integration was requested, so '
      'this run fails.',
    );
  });

  test('notRun takes the exit code the caller names', () {
    const verdict = SuiteVerdict.notRun('Android', 'no device', exitCode: 2);

    expect(verdict.exitCode, 2);
    expect(verdict.isFailure, isTrue);
  });

  test('every field a summary table prints survives construction', () {
    final log = File('/tmp/run/unit.log');
    final passed = SuiteVerdict.passed(
      'Unit tests',
      duration: const Duration(seconds: 5),
      logFile: log,
    );
    const refused = SuiteVerdict.notRun('Android native', 'no JDK 17');

    expect(passed.label, 'Unit tests');
    expect(passed.duration, const Duration(seconds: 5));
    expect(passed.logFile, log);
    expect(passed.reason, isEmpty);
    expect(refused.reason, 'no JDK 17');
    expect(refused.logFile, isNull);
    expect(refused.duration, Duration.zero);
  });
}
