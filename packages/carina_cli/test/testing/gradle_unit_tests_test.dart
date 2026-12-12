import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/proc/suite_runner.dart';
import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:carina_cli/src/testing/gradle_unit_tests.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/native_project.dart';
import '../helpers/recording_process_starter.dart';
import '../helpers/testing_project.dart';

const _task = ':app:testDebugUnitTest';

/// Runs the Android branch over [host] and hands back its verdict.
Future<SuiteVerdict> runBranch(
  TargetApp app,
  RecordingProcessStarter host, {
  String? javaHome,
  bool rerun = false,
  String task = _task,
}) => runGradleUnitTests(
  app: app,
  runner: SuiteRunner(
    starter: host.call,
    log: RunLog.create(appRoot: app.root, kind: 'native'),
    terminal: RecordingStdout(),
  ),
  starter: host.call,
  task: task,
  rerun: rerun,
  javaHomeOverride: javaHome,
);

void main() {
  test('the default argv runs the task and cleans nothing', () {
    expect(gradleUnitArgv(task: _task, rerun: false), [
      _task,
      '--console=plain',
    ]);
  });

  test('--rerun adds --rerun-tasks and leaves the clean to the prelude', () {
    expect(gradleUnitArgv(task: _task, rerun: true), [
      _task,
      '--rerun-tasks',
      '--console=plain',
    ]);
  });

  test('the clean is its own argv, never folded into the task', () {
    expect(gradleCleanArgv, ['clean', '--console=plain']);
    expect(gradleUnitArgv(task: _task, rerun: true), isNot(contains('clean')));
  });

  test('a clean that succeeded reports nothing to the caller', () async {
    final app = nativeApp();
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    final refused = await runGradleClean(
      app: app,
      runner: SuiteRunner(
        starter: host.call,
        log: RunLog.create(appRoot: app.root, kind: 'native'),
        terminal: RecordingStdout(),
      ),
      starter: host.call,
      javaHomeOverride: jdk,
    );

    expect(refused, isNull);
    expect(host.calls.last.arguments, ['clean', '--console=plain']);
  });

  test('the wrapper is spawned by absolute path from android/', () async {
    final app = nativeApp();
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    final verdict = await runBranch(app, host, javaHome: jdk);

    expect(verdict.isFailure, isFalse, reason: verdict.message);
    final gradle = host.calls.last;
    expect(
      gradle.executable,
      p.absolute(p.join(app.root, 'android', 'gradlew')),
    );
    expect(gradle.workingDirectory, p.absolute(p.join(app.root, 'android')));
    expect(gradle.arguments, [_task, '--console=plain']);
  });

  test('the task is whatever the caller passed', () async {
    final app = nativeApp();
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    await runBranch(
      app,
      host,
      javaHome: jdk,
      task: ':app:testProdDebugUnitTest',
    );

    expect(host.calls.last.arguments.first, ':app:testProdDebugUnitTest');
  });

  test('JAVA_HOME is set on the child and on nothing else', () async {
    final app = nativeApp();
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    await runBranch(app, host, javaHome: jdk);

    expect(host.calls.last.environment, {'JAVA_HOME': jdk});
    expect(host.calls.first.environment, isNull);
    expect(Platform.environment['JAVA_HOME'], isNot(jdk));
  });

  test('no Gradle wrapper is a failure naming the way out', () async {
    final app = nativeApp(wrapper: false);
    final host = nativeHost();

    final verdict = await runBranch(app, host);

    expect(verdict.isFailure, isTrue);
    expect(verdict.reason, contains('flutter pub get'));
    expect(verdict.reason, contains('--skip-android'));
    expect(host.calls, isEmpty);
  });

  test('no usable JDK is a failure, and Gradle never runs', () async {
    // The defect this phase fixes: fablum logs "Skipped — no usable JDK" and
    // exits 0 with the whole Android suite unrun.
    final app = nativeApp();
    final host = nativeHost();

    final verdict = await runBranch(app, host);

    expect(verdict.isFailure, isTrue);
    expect(verdict.reason, contains('--java-home'));
    expect(verdict.reason, contains('--skip-android'));
    expect(host.argv.where((call) => call.contains('gradlew')), isEmpty);
  });

  test('a Gradle exit of 1 is a failure', () async {
    final app = nativeApp();
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk, gradle: 1);

    final verdict = await runBranch(app, host, javaHome: jdk);

    expect(verdict.isFailure, isTrue);
    expect(verdict.exitCode, 1);
  });
}
