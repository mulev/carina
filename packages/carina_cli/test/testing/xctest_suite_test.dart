import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/proc/suite_runner.dart';
import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:carina_cli/src/testing/xctest_suite.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';
import '../helpers/testing_project.dart';

const _simulator = 'B1C2D3E4-0000-0000-0000-000000000001';
const _phone = '00008030-001A2B3C4D5E6F70';

/// One `flutter devices --machine` row.
Map<String, Object?> deviceRow({
  required String id,
  required bool emulator,
  String platform = 'ios',
}) => {
  'id': id,
  'name': emulator ? 'iPhone 16 Pro' : 'Mike iPhone',
  'targetPlatform': platform,
  'emulator': emulator,
};

/// A host answering every tool the iOS branch runs.
///
/// [states] is read live, so a case can have `xcodebuild` tear its simulator
/// down through [spy] the way the real one does.
RecordingProcessStarter iosHost({
  List<Map<String, Object?>> devices = const [],
  Map<String, String> states = const {},
  bool xcrun = true,
  int bootstatus = 0,
  int shutdown = 0,
  int scan = 0,
  int build = 0,
  int xcodebuild = 0,
  void Function(RecordedStart call)? spy,
}) => RecordingProcessStarter((call) {
  spy?.call(call);
  if (call.executable == 'xcrun') {
    if (call.arguments.first == '--find') {
      return scriptedProcess(exitCode: xcrun ? 0 : 1);
    }
    return switch (call.arguments[1]) {
      'list' => scriptedProcess(
        stdout: [
          jsonEncode({
            'devices': {
              'com.apple.CoreSimulator.SimRuntime.iOS-18-0': [
                for (final entry in states.entries)
                  {'udid': entry.key, 'state': entry.value},
              ],
            },
          }),
        ],
      ),
      'bootstatus' => scriptedProcess(exitCode: bootstatus),
      _ => scriptedProcess(exitCode: shutdown),
    };
  }
  if (call.arguments.first == 'devices') {
    return scriptedProcess(
      stderr: const ['Unable to list devices'],
      stdout: [jsonEncode(devices)],
      exitCode: scan,
    );
  }
  if (call.arguments.first == 'build') return scriptedProcess(exitCode: build);
  return scriptedProcess(exitCode: xcodebuild);
});

TargetApp iosApp() {
  final root = Directory.systemTemp.createTempSync('carina_xctest_');
  addTearDown(() => root.deleteSync(recursive: true));
  return TargetApp.at(root.path);
}

Future<SuiteVerdict> runBranch(
  TargetApp app,
  RecordingProcessStarter host, {
  bool hostIsMacOS = true,
  String? requestedDevice,
  String? iosClass,
}) => runXcTestSuite(
  app: app,
  runner: SuiteRunner(
    starter: host.call,
    log: RunLog.create(appRoot: app.root, kind: 'native'),
    terminal: RecordingStdout(),
  ),
  starter: host.call,
  hostIsMacOS: hostIsMacOS,
  requestedDevice: requestedDevice,
  iosClass: iosClass,
);

/// A host with one booted simulator and every tool succeeding.
RecordingProcessStarter happyHost({
  void Function(RecordedStart call)? spy,
  Map<String, String>? states,
}) => iosHost(
  devices: [deviceRow(id: _simulator, emulator: true)],
  states: states ?? {_simulator: 'Booted'},
  spy: spy,
);

void main() {
  test('a non-macOS host is a failure, and nothing is spawned', () async {
    final host = iosHost();

    final verdict = await runBranch(iosApp(), host, hostIsMacOS: false);

    expect(verdict.isFailure, isTrue);
    expect(verdict.reason, contains('--skip-ios'));
    expect(host.calls, isEmpty);
  });

  test('no xcrun is a failure naming the command-line tools', () async {
    final host = iosHost(xcrun: false);

    final verdict = await runBranch(iosApp(), host);

    expect(verdict.isFailure, isTrue);
    expect(verdict.reason, contains('command-line tools'));
    expect(verdict.reason, contains('--skip-ios'));
  });

  test('no simulator is a failure, and no build is attempted', () async {
    final host = iosHost();

    final verdict = await runBranch(iosApp(), host);

    expect(verdict.isFailure, isTrue);
    expect(verdict.reason, contains('--skip-ios'));
    expect(host.argv.where((call) => call.contains('build ios')), isEmpty);
  });

  test('boots a shut-down simulator when the scan lists none', () async {
    // `flutter devices --device-connection=attached` never reports a
    // shut-down simulator, so without this fallback the epic's
    // stopped-virtual tier is unreachable on iOS and every phase-exit run
    // depends on a human having left one booted.
    final host = iosHost(states: const {_simulator: 'Shutdown'});

    final verdict = await runBranch(iosApp(), host);

    expect(verdict.isFailure, isFalse);
    expect(host.argv, contains('xcrun simctl bootstatus $_simulator -b'));
    expect(host.argv, contains(contains('build ios')));
    // Booted by this run, so the restore shuts it down again.
    expect(host.argv, contains('xcrun simctl shutdown $_simulator'));
  });

  test('a host with no simulator at all is still a failure', () async {
    final host = iosHost();

    final verdict = await runBranch(iosApp(), host);

    expect(verdict.isFailure, isTrue);
    expect(host.argv, isNot(contains(contains('simctl bootstatus'))));
  });

  test('an unreadable device list is a failure, not an empty list', () async {
    final host = iosHost(scan: 1);

    final verdict = await runBranch(iosApp(), host);

    expect(verdict.isFailure, isTrue);
    expect(verdict.reason, contains('--skip-ios'));
    expect(host.argv.where((call) => call.contains('build ios')), isEmpty);
  });

  test(
    'a simulator that will not boot is a failure before the build',
    () async {
      final host = iosHost(
        devices: [deviceRow(id: _simulator, emulator: true)],
        states: {_simulator: 'Shutdown'},
        bootstatus: 1,
      );

      final verdict = await runBranch(iosApp(), host);

      expect(verdict.isFailure, isTrue);
      expect(host.argv.where((call) => call.contains('build ios')), isEmpty);
    },
  );

  test('the simulator build runs before xcodebuild', () async {
    final app = iosApp();
    final host = happyHost();

    final verdict = await runBranch(app, host);

    expect(verdict.isFailure, isFalse, reason: verdict.message);
    final build = host.calls.firstWhere((c) => c.arguments.first == 'build');
    final xcode = host.calls.firstWhere((c) => c.executable == 'xcodebuild');
    expect(build.arguments, ['build', 'ios', '--simulator', '--debug']);
    expect(build.workingDirectory, isNotNull);
    expect(host.calls.indexOf(build), lessThan(host.calls.indexOf(xcode)));
  });

  test('a failed build means xcodebuild never runs', () async {
    final host = iosHost(
      devices: [deviceRow(id: _simulator, emulator: true)],
      states: {_simulator: 'Booted'},
      build: 1,
    );

    final verdict = await runBranch(iosApp(), host);

    expect(verdict.isFailure, isTrue);
    expect(host.argv.where((call) => call.startsWith('xcodebuild')), isEmpty);
  });

  test('xcodebuild runs the whole RunnerTests target from ios/', () async {
    final app = iosApp();
    final host = happyHost();

    await runBranch(app, host);

    final xcode = host.calls.firstWhere((c) => c.executable == 'xcodebuild');
    expect(xcode.arguments, [
      'test',
      '-workspace',
      'Runner.xcworkspace',
      '-scheme',
      'Runner',
      '-configuration',
      'Debug',
      '-destination',
      'id=$_simulator',
      '-only-testing:RunnerTests',
    ]);
    expect(xcode.workingDirectory, endsWith('ios'));
  });

  test('--ios-class narrows the target and moves nothing else', () async {
    final host = happyHost();

    await runBranch(iosApp(), host, iosClass: 'CarPlayMediaIntentHandlerTests');

    final xcode = host.calls.firstWhere((c) => c.executable == 'xcodebuild');
    expect(
      xcode.arguments.last,
      '-only-testing:RunnerTests/CarPlayMediaIntentHandlerTests',
    );
    expect(xcode.arguments.length, 10);
  });

  test('an xcodebuild exit of 1 is a failure', () async {
    final host = iosHost(
      devices: [deviceRow(id: _simulator, emulator: true)],
      states: {_simulator: 'Booted'},
      xcodebuild: 1,
    );

    final verdict = await runBranch(iosApp(), host);

    expect(verdict.isFailure, isTrue);
  });

  test('a simulator this run booted is shut down and not re-booted', () async {
    final host = iosHost(
      devices: [deviceRow(id: _simulator, emulator: true)],
      states: {_simulator: 'Shutdown'},
    );

    await runBranch(iosApp(), host);

    final shutdown = host.argv.indexOf('xcrun simctl shutdown $_simulator');
    expect(shutdown, isNot(-1));
    expect(host.argv.skip(shutdown).where((c) => c.contains('boot')), isEmpty);
  });

  test('a pre-booted simulator xcodebuild tore down comes back', () async {
    final states = {_simulator: 'Booted'};
    final host = happyHost(
      states: states,
      // xcodebuild tears down its test destination on the way out, taking a
      // simulator it did not boot with it.
      spy: (call) {
        if (call.executable == 'xcodebuild') states[_simulator] = 'Shutdown';
      },
    );

    await runBranch(iosApp(), host);

    expect(host.argv, contains('xcrun simctl bootstatus $_simulator -b'));
    expect(
      host.argv.where((call) => call.contains('simctl shutdown')),
      isEmpty,
    );
  });

  test('a pre-booted simulator still up is left alone', () async {
    final host = happyHost();

    await runBranch(iosApp(), host);

    expect(
      host.argv.where((call) => call.contains('simctl shutdown')),
      isEmpty,
    );
    expect(host.argv.where((call) => call.contains('bootstatus')), isEmpty);
  });

  test('a restore that fails leaves a passing verdict passing', () async {
    final host = iosHost(
      devices: [deviceRow(id: _simulator, emulator: true)],
      states: {_simulator: 'Shutdown'},
      shutdown: 1,
    );

    final verdict = await runBranch(iosApp(), host);

    expect(verdict.isFailure, isFalse, reason: verdict.message);
  });

  test('a physical iPhone is never a candidate', () async {
    final host = iosHost(
      devices: [deviceRow(id: _phone, emulator: false)],
      states: const {},
    );

    final verdict = await runBranch(iosApp(), host);

    expect(verdict.isFailure, isTrue);
    expect(verdict.reason, contains('no simulator'));
  });

  test('--ios-device is taken unchecked', () async {
    const named = 'FFFFFFFF-0000-0000-0000-00000000FFFF';
    final host = iosHost(
      devices: [deviceRow(id: _simulator, emulator: true)],
      states: {_simulator: 'Booted'},
    );

    await runBranch(iosApp(), host, requestedDevice: named);

    final xcode = host.calls.firstWhere((c) => c.executable == 'xcodebuild');
    expect(xcode.arguments, contains('id=$named'));
  });

  group('pickBootedSimulator', () {
    const second = 'B1C2D3E4-0000-0000-0000-000000000002';
    RecordingProcessStarter twoBooted() => iosHost(
      devices: [
        deviceRow(id: _simulator, emulator: true),
        deviceRow(id: second, emulator: true),
      ],
      states: {_simulator: 'Booted', second: 'Booted'},
    );

    test(
      'with a terminal, several booted simulators are asked about',
      () async {
        final questions = <String>[];

        final picked = await pickBootedSimulator(
          app: iosApp(),
          starter: twoBooted().call,
          interactive: true,
          ask: (question) {
            questions.add(question);
            return '2';
          },
        );

        expect(questions, hasLength(1));
        expect(picked, second);
      },
    );

    test('without a terminal, the first is taken unasked', () async {
      final picked = await pickBootedSimulator(
        app: iosApp(),
        starter: twoBooted().call,
        interactive: false,
        ask: (_) => fail('asked with no terminal'),
      );

      expect(picked, _simulator);
    });

    test('an unreadable device list leaves the choice to the branch', () async {
      final picked = await pickBootedSimulator(
        app: iosApp(),
        starter: iosHost(scan: 1).call,
        interactive: true,
      );

      expect(picked, isNull);
    });
  });
}
