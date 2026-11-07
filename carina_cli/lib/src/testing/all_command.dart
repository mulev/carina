import 'dart:io';

import 'package:args/command_runner.dart';

import '../doctor/target_app.dart';
import '../proc/process_host.dart';
import '../proc/run_log.dart';
import '../schema/carina_yaml.dart';
import 'dependency_resolution.dart';
import 'orchestrator.dart';
import 'suite_fanout.dart';
import 'suite_selection.dart';
import 'suite_summary.dart';

/// Runs the unit, native and integration suites in one go, fastest first.
///
/// The port of `fablum/scripts/run_all_tests.sh`, flag for flag (:20-43). It
/// spawns nothing itself: it decides which suites run, hands each the flags it
/// implements (:239-262), resolves dependencies once for the whole run, and
/// prints one verdict.
///
/// ```sh
/// carina test all --skip-integration --no-rerun --root ../fablum
/// ```
///
/// Exit codes: `0` everything asked for ran and passed; `1` a suite failed or
/// could not run; `2` the invocation itself is wrong — every suite excluded,
/// or a `carina.yaml` this command cannot read; `130` on an interrupt.
class AllCommand extends Command<int> {
  /// Registers the flag surface. [starter] is injectable so a suite can drive
  /// the whole command with nothing spawned, and [interrupts] replaces the
  /// real signal source so a suite can raise one.
  ///
  /// An injected starter means a test owns this process, so the host listens
  /// to an empty stream instead: installing a SIGINT handler there would take
  /// Ctrl-C away from the test runner itself.
  AllCommand({ProcessStarter? starter, Stream<ProcessSignal>? interrupts})
    : _starter = starter ?? Process.start,
      _interrupts =
          interrupts ??
          (starter == null ? null : Stream<ProcessSignal>.empty()) {
    // The flag surface `fablum/scripts/run_all_tests.sh:20-43` accepts,
    // written as the table it is: one line per flag, in the order `--help`
    // prints them. What each one reaches is in `docs/04-development/cli.md`.
    for (final (name, help) in const [
      ('skip-unit', 'Skip the Dart unit and widget tests.'),
      ('skip-native', 'Skip the Kotlin and Swift unit tests.'),
      ('skip-integration', 'Skip the device-bound integration suite.'),
      ('unit-only', 'Run only the unit and widget tests.'),
      ('native-only', 'Run only the native unit tests.'),
      ('integration-only', 'Run only the integration suite.'),
      ('skip-android', 'Skip Android in every suite that has one.'),
      ('skip-ios', 'Skip iOS in every suite that has one.'),
      ('fail-fast', 'Stop after the first failing suite.'),
      ('no-rerun', "Reuse Android's Gradle cache (default: clean rebuild)."),
      ('clean', 'Delete the integration failure artifacts first.'),
      ('parallel', "Run a suite's platform branches concurrently."),
    ]) {
      argParser.addFlag(name, negatable: false, help: help);
    }
    argParser
      ..addOption(
        'android-device',
        help: 'Android device or emulator id (integration).',
      )
      ..addOption(
        'ios-device',
        help: 'iOS simulator udid (native and integration).',
      )
      ..addOption(
        'ios-class',
        help: 'Run one XCTest class, e.g. HelpSheetTests (native iOS).',
      )
      ..addFlag(
        'verbose',
        abbr: 'v',
        negatable: false,
        help: 'Stream full tool output for every suite.',
      );
  }

  final ProcessStarter _starter;
  final Stream<ProcessSignal>? _interrupts;

  @override
  String get name => 'all';

  @override
  String get description =>
      'Run the unit, native and integration suites in one go, fastest first.';

  @override
  String get invocation =>
      'carina test all [--skip-unit] [--skip-native] [--skip-integration] '
      '[--unit-only] [--native-only] [--integration-only] [--skip-android] '
      '[--skip-ios] [--android-device <id>] [--ios-device <udid>] '
      '[--ios-class <Class>] [--fail-fast] [--no-rerun] [--clean] '
      '[--parallel] [--verbose]';

  @override
  Future<int> run() async {
    final skipped = skippedSuites(argResults!);
    if (skipped.length == TestSuiteId.values.length) {
      // The guard the brick added and fablum lacks
      // (`__brick__/scripts/run_all_tests.sh:230-233`), at exit 2 rather than
      // its 1: a run that checks nothing is an invocation to fix, not a
      // suite to retry.
      print(
        '  ✗ every suite was excluded by a flag, so this run would check '
        'nothing. Drop one of the --skip-*/--*-only flags.',
      );
      return 2;
    }

    final app = TargetApp.at(globalResults!['root']! as String);
    final source = File(app.carinaYaml);
    if (!source.existsSync()) {
      print('no carina.yaml at ${app.root}; nothing to test');
      return 2;
    }
    final CarinaYaml config;
    try {
      config = CarinaYaml.parse(
        source.readAsStringSync(),
        path: app.carinaYaml,
      );
    } on CarinaSchemaError catch (error) {
      print('  ✗ $error');
      return 2;
    }

    // The one command that drives every suite is the one place a Ctrl-C has
    // to reach every child, so this is where the host is built. Every suite
    // spawns through `host.start`, which is what makes the whole tree
    // reachable from the handler.
    final host = ProcessHost(start: _starter, interrupts: _interrupts);
    try {
      // `interrupted` completes with 130 once the children are signalled.
      // The summary is deliberately not printed on that path, exactly as
      // fablum's `trap 'exit 2' INT TERM` (:128) prints none.
      return await Future.any([
        _runAll(app, config, skipped, host.start),
        host.interrupted,
      ]);
    } finally {
      await host.dispose();
    }
  }

  /// Dispatches the suites this invocation asked for and reports one verdict.
  Future<int> _runAll(
    TargetApp app,
    CarinaYaml config,
    Set<TestSuiteId> skipped,
    ProcessStarter starter,
  ) async {
    // One run directory for all three suites — fablum's `test_logs/all_tests`
    // shape (:131-133) plus the pid that keeps two concurrent runs from
    // overwriting each other's logs.
    final log = RunLog.create(appRoot: app.root, kind: 'all_tests');
    void tee(String line) {
      print(line);
      log.summary.writeln(line);
    }

    // The header fablum prints before the first suite (:268-269): the tree
    // under test and where to read what happens next.
    tee('Project:   ${app.root}');
    tee('Logs:      ${log.directory.path}');

    // One resolution for the whole run, shared with every suite: three
    // suites each resolving their own would touch the lock three times and
    // break fablum selftest assertion 2.
    final context = (
      args: argResults!,
      app: app,
      config: config,
      log: log,
      dependencies: DependencyResolution(starter: starter),
      starter: starter,
      skipped: skipped,
    );

    final wall = Stopwatch()..start();
    final blocked = await context.dependencies.resolveOnce(appRoot: app.root);
    final verdicts = blocked != null
        ? [blocked]
        : await runSuites(
            suiteDispatches(context),
            failFast: argResults!.flag('fail-fast'),
            log: tee,
          );
    wall.stop();

    summaryLines(
      verdicts,
      wall: wall.elapsed,
      logDir: log.directory.path,
    ).forEach(tee);
    await log.summary.flush();
    return exitCodeFor(verdicts);
  }
}
