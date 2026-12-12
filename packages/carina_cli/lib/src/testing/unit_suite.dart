import '../proc/suite_runner.dart';
import '../proc/suite_verdict.dart';
import '../proc/tool_paths.dart';
import '../schema/tests_config.dart';
import 'dependency_resolution.dart';

/// The label this suite reports under, in logs and in the summary table.
const unitSuiteLabel = 'Unit / widget tests';

/// Runs the app's Dart unit and widget tests.
///
/// Resolves dependencies through [dependencies] first and returns that step's
/// verdict without spawning `flutter test` when it fails: a suite that could
/// not run is a failure, not a skip.
///
/// `--no-pub` is the half of the lock-safety contract that holds once
/// resolution is done — `flutter test` otherwise runs an implicit `pub get`
/// that can rewrite the lock the previous step just enforced
/// (`run_all_tests.sh:157-159,176`).
///
/// [verbose] streams everything the child prints; otherwise the app's own
/// `tests.noise` keeps its log lines out of the live view and still writes
/// them to the run log. [coverage] writes `coverage/lcov.info`, which is what
/// the codecov rows in CI upload.
Future<SuiteVerdict> runUnitSuite({
  required String appRoot,
  required CarinaTestsConfig tests,
  required DependencyResolution dependencies,
  required SuiteRunner runner,
  bool verbose = false,
  bool coverage = false,
}) async {
  final aborted = await dependencies.resolveOnce(appRoot: appRoot);
  if (aborted != null) return aborted;
  return runner.run(
    label: unitSuiteLabel,
    logName: 'unit',
    executable: toolPath('flutter', appRoot),
    arguments: [
      'test',
      '--no-pub',
      if (coverage) '--coverage',
      // One option, not one per tag: `flutter test`'s `--exclude-tags` is
      // single-valued and reads its value as a boolean selector
      // (`flutter_tools/lib/src/commands/test.dart:110-114`).
      if (tests.excludeTags.isNotEmpty) ...[
        '--exclude-tags',
        tests.excludeTags.join(' || '),
      ],
    ],
    workingDirectory: appRoot,
    noise: verbose ? null : tests.noise,
  );
}
