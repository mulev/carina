import 'dart:io';

import 'package:args/command_runner.dart';

import '../doctor/target_app.dart';
import '../proc/process_host.dart';
import '../proc/run_log.dart';
import '../proc/suite_runner.dart';
import '../schema/carina_yaml.dart';
import 'dependency_resolution.dart';
import 'unit_suite.dart';

/// Runs the app's Dart unit and widget tests.
///
/// ```sh
/// carina test unit --root ../fablum
/// ```
class UnitCommand extends Command<int> {
  /// Registers the option surface. [starter] is injectable so a suite can
  /// drive the command without spawning anything, and [interrupts] replaces
  /// the real signal source so a suite can raise one.
  UnitCommand({this._starter, this._interrupts}) {
    argParser
      ..addFlag(
        'verbose',
        abbr: 'v',
        negatable: false,
        help:
            "Stream the suite's full output instead of filtering the app's "
            'own log noise from the terminal.',
      )
      ..addFlag(
        'coverage',
        negatable: false,
        help: 'Write coverage/lcov.info, which is what CI uploads to codecov.',
      );
  }

  final ProcessStarter? _starter;
  final Stream<ProcessSignal>? _interrupts;

  @override
  String get name => 'unit';

  @override
  String get description =>
      'Run the Dart unit and widget tests, without touching any lock file.';

  @override
  String get invocation => 'carina test unit [--verbose] [--coverage]';

  @override
  Future<int> run() async {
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

    // Nothing above this line spawns, so nothing above it needs a host.
    return withProcessHost(starter: _starter, interrupts: _interrupts, (
      start,
      _,
    ) async {
      // One run log per invocation, so the suite's output and anything the
      // resolution printed share a run directory.
      final log = RunLog.create(appRoot: app.root, kind: 'unit');
      final verdict = await runUnitSuite(
        appRoot: app.root,
        tests: config.tests,
        dependencies: DependencyResolution(starter: start),
        runner: SuiteRunner(starter: start, log: log),
        verbose: argResults!.flag('verbose'),
        coverage: argResults!.flag('coverage'),
      );
      return verdict.isFailure ? 1 : 0;
    });
  }
}
