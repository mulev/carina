import 'dart:io';

import 'package:args/command_runner.dart';

import '../doctor/target_app.dart';
import '../proc/process_host.dart';
import '../proc/run_log.dart';
import '../schema/carina_yaml.dart';
import 'native_suite.dart';

/// Runs the platform-native unit tests that live outside `flutter test`.
///
/// Android's are Kotlin/JVM tests behind a Gradle task; iOS's are Swift XCTest
/// cases behind `xcodebuild`. Neither needs a physical device: Android's run
/// on the JVM, and XCTest's destination here is a simulator.
///
/// ```sh
/// carina test native --skip-ios --root ../fablum
/// ```
class NativeTestCommand extends Command<int> {
  /// Registers the option surface. [starter] is injectable so a suite can
  /// drive the whole command with no Gradle, no Xcode and no simulator,
  /// [interrupts] replaces the real signal source so a suite can raise one,
  /// and [hostIsMacOS] stands in for `Platform.isMacOS`.
  NativeTestCommand({this._starter, this._interrupts, this._hostIsMacOS}) {
    argParser
      ..addFlag(
        'skip-android',
        negatable: false,
        help: 'Skip the Android suite. A skip you asked for: exit 0.',
      )
      ..addFlag(
        'skip-ios',
        negatable: false,
        help: 'Skip the iOS suite. A skip you asked for: exit 0.',
      )
      ..addFlag(
        'rerun',
        help:
            'Force a clean Android rebuild: `clean` plus --rerun-tasks, so '
            'nothing is reported UP-TO-DATE. --no-rerun is the default and '
            'what the phase-exit validator row uses.',
      )
      ..addOption(
        'java-home',
        help:
            'Use this JDK instead of detecting one. A path that is not a JDK '
            '17+ fails the run rather than falling back to another.',
      )
      ..addOption('ios-device', help: 'Simulator udid to test on.')
      ..addOption(
        'ios-class',
        help: 'Run one XCTest class, e.g. CarPlayMediaIntentHandlerTests.',
      )
      ..addFlag(
        'verbose',
        abbr: 'v',
        negatable: false,
        help: 'Stream full tool output instead of the signal lines.',
      )
      ..addFlag(
        'parallel',
        negatable: false,
        help: 'Run the Android and iOS branches concurrently.',
      );
  }

  final ProcessStarter? _starter;
  final Stream<ProcessSignal>? _interrupts;
  final bool? _hostIsMacOS;

  @override
  String get name => 'native';

  @override
  String get description =>
      'Run the Kotlin and Swift unit tests that live outside `flutter test`.';

  @override
  String get invocation =>
      'carina test native [--skip-android] [--skip-ios] [--rerun] '
      '[--java-home <path>] [--ios-device <udid>] [--ios-class <Class>] '
      '[--parallel] [--verbose]';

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
      final verdict = await runNativeSuite(
        NativeSuiteOptions(
          app: app,
          starter: start,
          // One run log per invocation, so both branches and the summary
          // share a run directory.
          log: RunLog.create(appRoot: app.root, kind: 'native'),
          gradleUnitTask: config.tests.gradleUnitTask,
          skipAndroid: argResults!.flag('skip-android'),
          skipIos: argResults!.flag('skip-ios'),
          rerun: argResults!.flag('rerun'),
          verbose: argResults!.flag('verbose'),
          parallel: argResults!.flag('parallel'),
          javaHome: argResults!.option('java-home'),
          iosDevice: argResults!.option('ios-device'),
          iosClass: argResults!.option('ios-class'),
          hostIsMacOS: _hostIsMacOS,
        ),
      );
      return verdict.isFailure ? 1 : 0;
    });
  }
}
