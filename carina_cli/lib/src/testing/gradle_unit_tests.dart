import 'dart:io';

import 'package:path/path.dart' as p;

import '../doctor/target_app.dart';
import '../proc/process_host.dart';
import '../proc/suite_runner.dart';
import '../proc/suite_verdict.dart';
import 'jdk_locator.dart';

/// The Gradle argv, which `--rerun` changes in one place.
///
/// Default — the test task alone. Gradle reports UP-TO-DATE and executes
/// nothing when the tree has not moved (`run_native_unit_tests.sh:36-38`),
/// which is what makes this row affordable on every phase exit.
///
/// `--rerun` — `--rerun-tasks` ignores every task optimization, up-to-date
/// *and* build cache, so everything recompiles and the tests run against a
/// fresh build (`run_native_unit_tests.sh:355-373`). The matching `clean` is
/// **not** here: it is [gradleCleanArgv], run once as a prelude before any
/// branch starts. See [runGradleClean] for why.
///
/// `--console=plain` is unconditional. The ANSI console rewrites lines in
/// place; the run log keeps those bytes verbatim and nobody can read the file
/// afterwards.
List<String> gradleUnitArgv({required String task, required bool rerun}) => [
  task,
  if (rerun) '--rerun-tasks',
  '--console=plain',
];

/// The argv of the `--rerun` clean, which deletes the app's build outputs.
const gradleCleanArgv = ['clean', '--console=plain'];

/// Runs [task] through the app's Gradle wrapper under a JDK [minJavaMajor]+.
///
/// Three failure sites, none of them a skip: no wrapper, no usable JDK, and a
/// non-zero Gradle exit. Each message names the flag that turns the suite off
/// on purpose, because that is the only exit this suite offers that is still
/// worth 0.
///
/// [tag] prefixes the live view when this branch shares a terminal with the
/// iOS one under `--parallel`.
Future<SuiteVerdict> runGradleUnitTests({
  required TargetApp app,
  required SuiteRunner runner,
  required ProcessStarter starter,
  required String task,
  required bool rerun,
  String? javaHomeOverride,
  String? tag,
}) => _runGradle(
  app: app,
  runner: runner,
  starter: starter,
  label: 'Android — $task',
  logName: 'android',
  arguments: gradleUnitArgv(task: task, rerun: rerun),
  javaHomeOverride: javaHomeOverride,
  tag: tag,
);

/// Deletes the app's Gradle build outputs, or says why it could not.
///
/// Null means the outputs are gone and the branches may start. Anything else
/// is a [SuiteVerdict.notRun] that fails the run: a clean that did not happen
/// leaves stale outputs behind, and a `--rerun` built on them cannot claim
/// the tests recompiled — which is the whole point of the mode.
///
/// **A prelude, never part of a branch.** `clean` deletes `<app>/build`, and
/// that is also where the iOS branch's `flutter build ios --simulator`
/// writes, so under `--parallel` the two raced in both directions — measured
/// 2026-11-07 on carina's own reference app, ten minutes apart. Gradle won
/// once (`xcodebuild: error: Could not resolve package dependencies`, the iOS
/// build failing in 0s) and Xcode won once (`java.io.IOException: Unable to
/// delete directory …/example/build`). `parallel_dispatch.dart:4-9` already
/// states the rule this broke: branches must never share a build path. Run
/// once, before anything is dispatched, nothing else is writing.
Future<SuiteVerdict?> runGradleClean({
  required TargetApp app,
  required SuiteRunner runner,
  required ProcessStarter starter,
  String? javaHomeOverride,
}) async {
  const label = 'Android — clean';
  final verdict = await _runGradle(
    app: app,
    runner: runner,
    starter: starter,
    label: label,
    logName: 'android_clean',
    arguments: gradleCleanArgv,
    javaHomeOverride: javaHomeOverride,
  );
  if (!verdict.isFailure) return null;
  // A missing wrapper or JDK is already a `notRun` whose reason is the
  // remedy; rewriting it would throw that away. Only a Gradle that ran and
  // exited non-zero needs the sentence below.
  if (verdict.isSkipped) return verdict;
  return SuiteVerdict.notRun(
    label,
    'gradlew clean exited ${verdict.exitCode}, so the build outputs are '
    'still there and a --rerun cannot prove the tests recompiled. Fix the '
    'clean, or pass --no-rerun or --skip-android.',
  );
}

/// Runs [arguments] through the app's Gradle wrapper under a JDK
/// [minJavaMajor]+, reporting as [label] and logging to [logName].
Future<SuiteVerdict> _runGradle({
  required TargetApp app,
  required SuiteRunner runner,
  required ProcessStarter starter,
  required String label,
  required String logName,
  required List<String> arguments,
  String? javaHomeOverride,
  String? tag,
}) async {
  // Absolute, for the reason `new/flutter_toolchain.dart:108-117` already
  // records: a relative executable and `File.existsSync` resolve against
  // different directories, and `--root .` is how fablum and komiro invoke
  // carina from a sibling checkout.
  final androidDir = p.absolute(app.platformDir('android'));
  final gradlew = p.join(androidDir, 'gradlew');
  if (!File(gradlew).existsSync()) {
    return SuiteVerdict.notRun(
      label,
      'no Gradle wrapper at $gradlew. Run `flutter pub get` in ${app.root}, '
      'or pass --skip-android.',
    );
  }

  final jdk = await locateJdkHome(
    starter: starter,
    override: javaHomeOverride,
    environment: Platform.environment,
    userHome: Platform.environment['HOME'],
  );
  if (jdk == null) {
    return SuiteVerdict.notRun(
      label,
      'no usable JDK $minJavaMajor+. Install one, pass --java-home <path>, '
      'or pass --skip-android.',
    );
  }

  return runner.run(
    label: label,
    logName: logName,
    executable: gradlew,
    arguments: arguments,
    workingDirectory: androidDir,
    // Scoped to this child on purpose: the developer's shell keeps whatever
    // JDK it had, and the iOS branch running beside this one under --parallel
    // is unaffected.
    environment: {'JAVA_HOME': jdk},
    tag: tag,
  );
}
