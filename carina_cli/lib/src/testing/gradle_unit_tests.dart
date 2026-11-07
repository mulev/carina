import 'dart:io';

import 'package:path/path.dart' as p;

import '../doctor/target_app.dart';
import '../proc/process_host.dart';
import '../proc/suite_runner.dart';
import '../proc/suite_verdict.dart';
import 'jdk_locator.dart';

/// The Gradle argv, which `--rerun` changes in two places.
///
/// Default — the test task alone. Gradle reports UP-TO-DATE and executes
/// nothing when the tree has not moved (`run_native_unit_tests.sh:36-38`),
/// which is what makes this row affordable on every phase exit.
///
/// `--rerun` — `clean` wipes the build outputs and `--rerun-tasks` ignores
/// every task optimization, up-to-date *and* build cache, so everything
/// recompiles and the tests run against a fresh build
/// (`run_native_unit_tests.sh:355-373`). Slower, and the only mode that
/// guarantees the tests actually executed.
///
/// `--console=plain` is unconditional. The ANSI console rewrites lines in
/// place; the run log keeps those bytes verbatim and nobody can read the file
/// afterwards.
List<String> gradleUnitArgv({required String task, required bool rerun}) => [
  if (rerun) 'clean',
  task,
  if (rerun) '--rerun-tasks',
  '--console=plain',
];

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
}) async {
  // Absolute, for the reason `new/flutter_toolchain.dart:108-117` already
  // records: a relative executable and `File.existsSync` resolve against
  // different directories, and `--root .` is how fablum and komiro invoke
  // carina from a sibling checkout.
  final androidDir = p.absolute(app.platformDir('android'));
  final gradlew = p.join(androidDir, 'gradlew');
  final label = 'Android — $task';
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
    logName: 'android',
    executable: gradlew,
    arguments: gradleUnitArgv(task: task, rerun: rerun),
    workingDirectory: androidDir,
    // Scoped to this child on purpose: the developer's shell keeps whatever
    // JDK it had, and the iOS branch running beside this one under --parallel
    // is unaffected.
    environment: {'JAVA_HOME': jdk},
    tag: tag,
  );
}
