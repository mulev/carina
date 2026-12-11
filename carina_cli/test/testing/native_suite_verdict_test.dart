import 'dart:async';

import 'package:carina_cli/src/testing/native_suite.dart';
import 'package:test/test.dart';

import '../helpers/native_project.dart';

/// What the suite answers, rather than what it spawned.
///
/// Its own file because `native_suite_test.dart` is already 230 lines of
/// dispatch and filtering cases: this phase's group is one behaviour — the
/// suite carries its branches' verdict instead of collapsing it to an exit
/// code — and growing that file to take its first LOC waiver would hide the
/// split rather than justify it.
void main() {
  test('both platforms skipped is a skipped suite, never a pass', () async {
    final host = nativeHost();

    final run = await runSuite(
      nativeApp(),
      host,
      skipAndroid: true,
      skipIos: true,
    );

    expect(run.verdict.isSkipped, isTrue);
    expect(run.verdict.isFailure, isFalse);
    expect(run.verdict.label, nativeSuiteLabel);
    expect(run.verdict.reason, contains('--skip-android'));
    expect(run.verdict.reason, contains('--skip-ios'));
  });

  test('one branch running among skips is a passing suite', () async {
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    final run = await runSuite(nativeApp(), host, javaHome: jdk, skipIos: true);

    expect(run.verdict.isSkipped, isFalse);
    expect(run.verdict.isFailure, isFalse);
    expect(run.verdict.label, nativeSuiteLabel);
  });

  test('a Gradle child that never exits is killed and reported', () async {
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk, gradleExit: Completer<int>().future);

    final run = await runSuite(
      nativeApp(),
      host,
      javaHome: jdk,
      skipIos: true,
      timeout: const Duration(milliseconds: 50),
    );

    expect(run.verdict.isFailure, isTrue);
    expect(run.terminal.text, contains('timed out'));
    expect(
      host.started.where((child) => child.killedWith != null).length,
      1,
      reason: 'the deadline kills the child it was waiting on',
    );
  });

  test('the native suite gets its own, longer deadline', () {
    // fablum's native suite passes in 27m 46s with Gradle cache reuse, and
    // the clean-rebuild form `finalize` runs is longer by an untimed amount.
    expect(nativeSuiteTimeout, const Duration(minutes: 90));
  });
}
