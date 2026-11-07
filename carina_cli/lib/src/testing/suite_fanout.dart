import 'package:args/args.dart';

import '../doctor/target_app.dart';
import '../proc/process_host.dart';
import '../proc/run_log.dart';
import '../proc/suite_runner.dart';
import '../proc/suite_verdict.dart';
import '../schema/carina_yaml.dart';
import 'dependency_resolution.dart';
import 'integration_command.dart';
import 'native_suite.dart';
import 'orchestrator.dart';
import 'suite_selection.dart';
import 'unit_suite.dart';

/// Everything one `carina test all` invocation hands to all three suites.
///
/// One log directory, one dependency resolution, one process seam: the three
/// facts that make the command more than three invocations in a row.
typedef SuiteContext = ({
  ArgResults args,
  TargetApp app,
  CarinaYaml config,
  RunLog log,
  DependencyResolution dependencies,
  ProcessStarter starter,
  Set<TestSuiteId> skipped,
});

/// The three suites, each wired to the flags it implements.
///
/// The port of the fan-out table at
/// `fablum/scripts/run_all_tests.sh:239-262`, in dispatch order. A suite the
/// selection flags excluded is marked rather than dropped, so the summary
/// still carries a row for it.
List<SuiteDispatch> suiteDispatches(SuiteContext context) => [
  _unit(context),
  _native(context),
  _integration(context),
];

/// The unit suite, which takes `--verbose` and nothing else — fablum forwards
/// nothing more to `flutter test` (:293-294).
SuiteDispatch _unit(SuiteContext context) => (
  id: TestSuiteId.unit,
  skipped: context.skipped.contains(TestSuiteId.unit),
  run: () => runUnitSuite(
    appRoot: context.app.root,
    tests: context.config.tests,
    dependencies: context.dependencies,
    runner: SuiteRunner(starter: context.starter, log: context.log),
    verbose: context.args.flag('verbose'),
  ),
);

/// The native suite, with the flags fablum forwards to it (:242-256).
///
/// `--rerun` is inverted on purpose. A clean rebuild is the orchestrator's
/// default (`RERUN=true`, :82) while cache reuse is the native runner's own,
/// so the delegate only ever sees the positive form: this passes
/// `rerun: true` unless `--no-rerun` was given, and a `--no-rerun` run drops
/// `clean` and `--rerun-tasks` from the Gradle invocation
/// (`run_native_unit_tests.sh:357-373`).
SuiteDispatch _native(SuiteContext context) => (
  id: TestSuiteId.native,
  skipped: context.skipped.contains(TestSuiteId.native),
  run: () => _verdictOf(
    TestSuiteId.native,
    () => runNativeSuite(
      NativeSuiteOptions(
        app: context.app,
        starter: context.starter,
        log: context.log,
        dependencies: context.dependencies,
        gradleUnitTask: context.config.tests.gradleUnitTask,
        skipAndroid: context.args.flag('skip-android'),
        skipIos: context.args.flag('skip-ios'),
        iosDevice: context.args.option('ios-device'),
        iosClass: context.args.option('ios-class'),
        rerun: !context.args.flag('no-rerun'),
        parallel: context.args.flag('parallel'),
        verbose: context.args.flag('verbose'),
      ),
    ),
  ),
);

/// The integration suite, with the flags fablum forwards to it (:250-262).
///
/// `--device`, `--all-devices` and `--file` are deliberately absent: they
/// belong to `carina test integration`, which is where a validators row that
/// needs one calls it directly.
SuiteDispatch _integration(SuiteContext context) => (
  id: TestSuiteId.integration,
  skipped: context.skipped.contains(TestSuiteId.integration),
  run: () => _verdictOf(
    TestSuiteId.integration,
    () async => (await runIntegrationSuite(
      app: context.app,
      config: context.config,
      starter: context.starter,
      log: context.log,
      dependencies: context.dependencies,
      androidDevice: context.args.option('android-device'),
      iosDevice: context.args.option('ios-device'),
      skipAndroid: context.args.flag('skip-android'),
      skipIos: context.args.flag('skip-ios'),
      clean: context.args.flag('clean'),
      parallel: context.args.flag('parallel'),
      verbose: context.args.flag('verbose'),
    )).exitCode,
  ),
);

/// [run]'s exit code as one timed verdict for [id].
///
/// The two device-bound suites report an exit code rather than a verdict:
/// each prints its own per-branch rows and merges them itself. The
/// orchestrator's row is the suite-level answer — did it pass, and how long
/// did it take — so a suite that could not run arrives here non-zero and
/// becomes a FAIL row, never a skip.
Future<SuiteVerdict> _verdictOf(
  TestSuiteId id,
  Future<int> Function() run,
) async {
  final started = DateTime.now();
  final code = await run();
  final elapsed = DateTime.now().difference(started);
  return code == 0
      ? SuiteVerdict.passed(id.label, duration: elapsed)
      : SuiteVerdict.failed(id.label, exitCode: code, duration: elapsed);
}
