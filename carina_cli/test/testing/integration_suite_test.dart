import 'dart:io';

import 'package:carina_cli/src/devices/emulator.dart';
import 'package:carina_cli/src/devices/simulator.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:carina_cli/src/testing/dependency_resolution.dart';
import 'package:carina_cli/src/testing/integration_suite.dart';
import 'package:carina_cli/src/testing/integration_targets.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/integration_project.dart';
import '../helpers/recording_process_starter.dart';
import '../helpers/sample_app.dart';
import '../helpers/testing_project.dart';

IntegrationTarget _target(
  String platform,
  String id, {
  bool virtual = false,
  bool running = true,
}) => (
  platform: platform,
  deviceId: id,
  label: '${platform == 'android' ? 'Android' : 'iOS'} — $id',
  isVirtual: virtual,
  isRunning: running,
);

RunLog _runLog(TargetApp app) =>
    RunLog.create(appRoot: app.root, kind: 'integration');

Future<IntegrationOutcome> _run(
  RecordingProcessStarter host, {
  required TargetApp app,
  required List<IntegrationTarget> targets,
  RunLog? log,
  List<SuiteVerdict> skips = const [],
  String? file,
  bool parallel = false,
  bool clean = false,
  RecordingStdout? terminal,
}) => IntegrationSuite(
  appRoot: app.root,
  config: configOf(app),
  starter: host.call,
  log: log ?? _runLog(app),
  targets: targets,
  dependencies: DependencyResolution(starter: host.call),
  simulators: SimulatorControl(starter: host.call),
  emulators: EmulatorControl(starter: host.call),
  skips: skips,
  file: file,
  parallel: parallel,
  clean: clean,
  terminal: terminal ?? RecordingStdout(),
).run();

int _pubGets(RecordingProcessStarter host) =>
    host.argv.where((line) => line.contains('pub get')).length;

bool _builtOn(RecordingProcessStarter host, String deviceId) => host.calls.any(
  (call) =>
      const {'test', 'drive'}.contains(call.arguments.first) &&
      deviceOf(call.arguments) == deviceId,
);

void main() {
  test('dependencies resolve exactly once, in every mode', () async {
    final app = integrationApp();
    final targets = [_target('android', 'AND1'), _target('ios', 'IOS1')];

    final sequential = integrationHost();
    await _run(sequential, app: app, targets: targets);
    final concurrent = integrationHost();
    await _run(concurrent, app: app, targets: targets, parallel: true);
    final single = integrationHost();
    await _run(
      single,
      app: app,
      targets: targets,
      file: 'integration_test/one_test.dart',
    );

    expect(_pubGets(sequential), 1);
    expect(_pubGets(concurrent), 1);
    expect(_pubGets(single), 1);
  });

  test('a target is reset, run through both phases, then cleaned up', () async {
    final app = integrationApp(
      deviceOnly: '["integration_test/gestures_test.dart"]',
    );
    final host = integrationHost();

    final outcome = await _run(
      host,
      app: app,
      targets: [_target('android', 'AND1')],
    );

    expect(outcome, IntegrationOutcome.passed);
    expect(stepsOf(host), [
      'git ls-files',
      'flutter pub',
      'adb pm clear',
      'flutter test',
      'flutter drive',
      'adb pm clear',
    ]);
    expect(host.argv[2], 'adb -s AND1 shell pm clear $fixtureApplicationId');
  });

  test('an iOS target is addressed by bundle id', () async {
    final app = integrationApp();
    final host = integrationHost(simulators: const {'IOS1': 'Booted'});

    await _run(
      host,
      app: app,
      targets: [_target('ios', 'IOS1', virtual: true)],
    );

    expect(
      host.argv,
      contains('xcrun simctl uninstall IOS1 dev.madbunnies.fablum'),
    );
  });

  test('every device_only file runs even when the first fails', () async {
    final app = integrationApp(
      deviceOnly:
          '["integration_test/a_test.dart", "integration_test/b_test.dart"]',
    );
    final host = integrationHost(failing: const {'AND1'});

    final outcome = await _run(
      host,
      app: app,
      targets: [_target('android', 'AND1')],
    );

    expect(outcome, IntegrationOutcome.failed);
    expect(host.argv.where((line) => line.contains('drive')), hasLength(2));
  });

  test('a shut-down simulator is booted before the first build', () async {
    final app = integrationApp();
    final host = integrationHost(simulators: const {'IOS1': 'Shutdown'});

    final outcome = await _run(
      host,
      app: app,
      targets: [_target('ios', 'IOS1', virtual: true, running: false)],
    );

    expect(outcome, IntegrationOutcome.passed);
    final steps = stepsOf(host);
    expect(steps, contains('xcrun bootstatus'));
    expect(
      steps.indexOf('xcrun bootstatus'),
      lessThan(steps.indexOf('flutter test')),
    );
  });

  test('a target that is already running is not booted again', () async {
    final app = integrationApp();
    final host = integrationHost(simulators: const {'IOS1': 'Booted'});

    await _run(
      host,
      app: app,
      targets: [_target('ios', 'IOS1', virtual: true)],
    );

    expect(stepsOf(host), isNot(contains('xcrun bootstatus')));
  });

  test('a simulator that will not boot fails the run alone', () async {
    final app = integrationApp();
    final terminal = RecordingStdout();
    final host = integrationHost(
      simulators: const {'IOS1': 'Shutdown'},
      bootFails: const {'IOS1'},
    );

    final outcome = await _run(
      host,
      app: app,
      targets: [
        _target('android', 'AND1'),
        _target('ios', 'IOS1', virtual: true, running: false),
      ],
      terminal: terminal,
    );

    expect(outcome, IntegrationOutcome.failed);
    expect(terminal.text, contains('NOT RUN'));
    expect(_builtOn(host, 'IOS1'), isFalse);
    expect(_builtOn(host, 'AND1'), isTrue);
  });

  test('--file mode reports the same skip and fails the same way', () async {
    final app = integrationApp();
    final terminal = RecordingStdout();
    final host = integrationHost(
      simulators: const {'IOS1': 'Shutdown'},
      bootFails: const {'IOS1'},
    );

    final outcome = await _run(
      host,
      app: app,
      targets: [
        _target('android', 'AND1'),
        _target('ios', 'IOS1', virtual: true, running: false),
      ],
      file: 'integration_test/one_test.dart',
      terminal: terminal,
    );

    expect(outcome, IntegrationOutcome.failed);
    expect(terminal.text, contains('NOT RUN'));
    expect(_builtOn(host, 'AND1'), isTrue);
  });

  test('--file runs on every platform that is not skipped', () async {
    final app = integrationApp();
    final host = integrationHost(simulators: const {'IOS1': 'Booted'});

    await _run(
      host,
      app: app,
      targets: [
        _target('android', 'AND1'),
        _target('ios', 'IOS1', virtual: true),
      ],
      file: 'integration_test/one_test.dart',
    );

    expect(_builtOn(host, 'AND1'), isTrue);
    expect(_builtOn(host, 'IOS1'), isTrue);
    expect(
      host.argv.where((line) => line.contains('--concurrency=1')),
      hasLength(2),
    );
  });

  test('--file naming a device_only entry runs through drive', () async {
    final app = integrationApp(
      deviceOnly: '["integration_test/gestures_test.dart"]',
    );
    final host = integrationHost();

    await _run(
      host,
      app: app,
      targets: [_target('android', 'AND1')],
      file: 'integration_test/gestures_test.dart',
    );

    expect(stepsOf(host), contains('flutter drive'));
    expect(stepsOf(host), isNot(contains('flutter test')));
  });

  test('a refused resolution fails the run with no device touched', () async {
    final app = integrationApp();
    final host = integrationHost(enforced: 1);

    final outcome = await _run(
      host,
      app: app,
      targets: [_target('android', 'AND1')],
    );

    expect(outcome, IntegrationOutcome.failed);
    expect(_builtOn(host, 'AND1'), isFalse);
    expect(stepsOf(host), isNot(contains('adb pm clear')));
  });

  test(
    '--clean empties the failure directories before the first spawn',
    () async {
      final app = integrationApp();
      final failures = [
        Directory(p.join(app.root, 'integration_test', 'failures')),
        Directory(p.join(app.root, 'test', 'failures')),
      ];
      for (final directory in failures) {
        File(p.join(directory.path, 'shot.png')).createSync(recursive: true);
      }
      var goneAtFirstSpawn = false;
      final host = integrationHost(
        spy: (call) =>
            goneAtFirstSpawn |= failures.every((d) => !d.existsSync()),
      );

      await _run(
        host,
        app: app,
        targets: [_target('android', 'AND1')],
        clean: true,
      );

      expect(goneAtFirstSpawn, isTrue);
      expect(failures.map((d) => d.existsSync()), everyElement(isFalse));
    },
  );

  test('two devices on one platform keep separate logs', () async {
    final app = integrationApp();
    final log = _runLog(app);
    final host = integrationHost();

    await _run(
      host,
      app: app,
      targets: [_target('android', 'AND1'), _target('android', 'AND2')],
      log: log,
    );

    final written = [
      for (final entity in log.directory.listSync()) p.basename(entity.path),
    ];
    expect(
      written,
      containsAll(['android_AND1_phase1.log', 'android_AND2_phase1.log']),
    );
  });

  test('a caller-requested skip leaves the run green', () async {
    final app = integrationApp();
    final terminal = RecordingStdout();
    final host = integrationHost();

    final outcome = await _run(
      host,
      app: app,
      targets: [_target('android', 'AND1')],
      skips: [const SuiteVerdict.skipped('iOS', 'explicitly skipped')],
      terminal: terminal,
    );

    expect(outcome, IntegrationOutcome.passed);
    expect(terminal.text, contains('iOS — skipped'));
    expect(terminal.text, contains('All requested suites ran and passed.'));
  });

  test(
    'both branches run under --parallel and neither masks the other',
    () async {
      final app = integrationApp();
      final log = _runLog(app);
      final host = integrationHost(
        simulators: const {'IOS1': 'Booted'},
        failing: const {'AND1'},
      );

      final outcome = await _run(
        host,
        app: app,
        targets: [
          _target('android', 'AND1'),
          _target('ios', 'IOS1', virtual: true),
        ],
        log: log,
        parallel: true,
      );

      expect(outcome, IntegrationOutcome.failed);
      expect(_builtOn(host, 'IOS1'), isTrue);
      final written = [
        for (final entity in log.directory.listSync()) p.basename(entity.path),
      ];
      expect(written, containsAll(['android_summary.log', 'ios_summary.log']));
    },
  );
}
