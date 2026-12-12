import 'dart:async';
import 'dart:io';

import 'package:test/test.dart';

import '../helpers/integration_project.dart';
import '../helpers/recording_process_starter.dart';
import '../helpers/testing_project.dart';

int _indexOf(RecordingProcessStarter host, String verb, String deviceId) =>
    host.calls.indexWhere(
      (call) =>
          call.arguments.first == verb && deviceOf(call.arguments) == deviceId,
    );

void main() {
  const phone = 'PHONE1';
  const simulator = 'B1C2D3E4-0000-0000-0000-000000000001';

  test('--device and --all-devices contradict each other', () async {
    final app = integrationApp();
    final host = integrationHost();

    final run = await runCarinaTest([
      'test',
      'integration',
      '--device',
      phone,
      '--all-devices',
      '--root',
      app.root,
    ], host.call);

    expect(run.code, 2);
    expect(run.out, contains('--all-devices'));
    expect(host.calls, isEmpty);
  });

  test('--file naming a file that is not there is a usage error', () async {
    final app = integrationApp();
    final host = integrationHost();

    final run = await runCarinaTest([
      'test',
      'integration',
      '--file',
      'nothing_test.dart',
      '--root',
      app.root,
    ], host.call);

    expect(run.code, 2);
    expect(run.out, contains('nothing_test.dart'));
    expect(host.calls, isEmpty);
  });

  test('device_only without the driver file is a usage error', () async {
    final app = integrationApp(
      deviceOnly: '["integration_test/gestures_test.dart"]',
      driver: false,
    );
    final host = integrationHost();

    final run = await runCarinaTest([
      'test',
      'integration',
      '--root',
      app.root,
    ], host.call);

    expect(run.code, 2);
    expect(run.out, contains('integration_test_driver.dart'));
    expect(host.calls, isEmpty);
  });

  test('a carina.yaml carina cannot read exits 2', () async {
    final app = appWithTests(tests: 'tests:\n  exclude_tag: [capture]');

    final run = await runCarinaTest([
      'test',
      'integration',
      '--root',
      app.root,
    ], integrationHost().call);

    expect(run.code, 2);
    expect(run.out, contains('exclude_tag'));
  });

  test('a run where every suite passes exits 0', () async {
    final app = integrationApp();
    final host = integrationHost(
      devices: [
        stubDevice(phone, platform: 'android-arm64', name: 'Pixel 8'),
        stubDevice(simulator, platform: 'ios', virtual: true),
      ],
      simulators: const {simulator: 'Booted'},
    );

    final run = await runCarinaTest([
      'test',
      'integration',
      '--root',
      app.root,
    ], host.call);

    expect(run.code, 0, reason: run.out);
    expect(run.out, contains('All requested suites ran and passed.'));
  });

  test('one failing device fails the run', () async {
    final app = integrationApp();
    final host = integrationHost(
      devices: [stubDevice(phone, platform: 'android-arm64')],
      failing: const {phone},
    );

    final run = await runCarinaTest([
      'test',
      'integration',
      '--skip-ios',
      '--root',
      app.root,
    ], host.call);

    expect(run.code, 1);
    expect(run.out, contains('One or more suites failed or did not run.'));
  });

  test('both platforms skipped is a usage error, not a green run', () async {
    final app = integrationApp();
    final host = integrationHost();

    final run = await runCarinaTest([
      'test',
      'integration',
      '--skip-android',
      '--skip-ios',
      '--root',
      app.root,
    ], host.call);

    // A `validators.conf` row that checks nothing must not report success,
    // and this command has nothing left to run.
    expect(run.code, 2);
    expect(run.out, contains('nothing to run'));
    expect(host.calls, isEmpty);
  });

  test('a declared platform with no device fails a passing run', () async {
    final app = integrationApp();
    final host = integrationHost(
      devices: [stubDevice(phone, platform: 'android-arm64')],
    );

    final run = await runCarinaTest([
      'test',
      'integration',
      '--root',
      app.root,
    ], host.call);

    expect(run.code, 1);
    expect(run.out, contains('NOT RUN'));
    expect(run.out, contains('--skip-ios'));
    // The Android suite still ran to completion.
    expect(_indexOf(host, 'test', phone), isNonNegative);
  });

  test('--all-devices runs the whole attached matrix', () async {
    final app = integrationApp();
    final host = integrationHost(
      devices: [
        stubDevice(phone, platform: 'android-arm64'),
        stubDevice('emulator-5554', platform: 'android-x64', virtual: true),
        stubDevice(simulator, platform: 'ios', virtual: true),
      ],
      simulators: const {simulator: 'Booted'},
    );

    final run = await runCarinaTest([
      'test',
      'integration',
      '--all-devices',
      '--root',
      app.root,
    ], host.call);

    expect(run.code, 0, reason: run.out);
    expect(_indexOf(host, 'test', phone), isNonNegative);
    expect(_indexOf(host, 'test', 'emulator-5554'), isNonNegative);
    expect(_indexOf(host, 'test', simulator), isNonNegative);
  });

  group('the full two-platform run', () {
    test(
      'resolves once, boots first, and runs both phases per device',
      () async {
        final app = integrationApp(
          deviceOnly: '["integration_test/gestures_test.dart"]',
        );
        final host = integrationHost(
          devices: [
            stubDevice(phone, platform: 'android-arm64', name: 'Pixel 8'),
            stubDevice(simulator, platform: 'ios', virtual: true),
          ],
          simulators: const {simulator: 'Shutdown'},
        );

        final run = await runCarinaTest([
          'test',
          'integration',
          '--parallel',
          '--root',
          app.root,
        ], host.call);

        expect(run.code, 0, reason: run.out);
        expect(
          host.argv.where((line) => line.contains('pub get')),
          hasLength(1),
        );
        final boot = host.calls.indexWhere(
          (call) =>
              call.executable == 'xcrun' && call.arguments[1] == 'bootstatus',
        );
        expect(boot, isNonNegative);
        expect(boot, lessThan(_indexOf(host, 'test', simulator)));
        expect(
          host.calls.where(
            (call) => const {'test', 'drive'}.contains(call.arguments.first),
          ),
          hasLength(4),
        );
        expect(
          _indexOf(host, 'test', phone),
          lessThan(_indexOf(host, 'drive', phone)),
        );
        expect(
          _indexOf(host, 'test', simulator),
          lessThan(_indexOf(host, 'drive', simulator)),
        );
      },
    );

    test(
      'a missing iOS device fails while Android runs to completion',
      () async {
        final app = integrationApp(
          deviceOnly: '["integration_test/gestures_test.dart"]',
        );
        final host = integrationHost(
          devices: [stubDevice(phone, platform: 'android-arm64')],
        );

        final run = await runCarinaTest([
          'test',
          'integration',
          '--parallel',
          '--root',
          app.root,
        ], host.call);

        expect(run.code, 1);
        expect(run.out, contains('NOT RUN'));
        expect(
          _indexOf(host, 'test', phone),
          lessThan(_indexOf(host, 'drive', phone)),
        );
      },
    );
  });

  test('the suite writes its logs under the app root', () async {
    final app = integrationApp();
    final host = integrationHost(
      devices: [stubDevice(phone, platform: 'android-arm64')],
    );

    await runCarinaTest([
      'test',
      'integration',
      '--skip-ios',
      '--root',
      app.root,
    ], host.call);

    expect(
      Directory('${app.root}/test_logs/integration').listSync().single.path,
      contains('run_'),
    );
  });

  test('an interrupt kills the device child and exits 130', () async {
    final app = integrationApp();
    final signals = StreamController<ProcessSignal>();
    addTearDown(signals.close);
    final hung = integrationHost(
      devices: [stubDevice(phone, platform: 'android-arm64')],
    );
    final starter = RecordingProcessStarter(
      (call) =>
          call.arguments.first == 'test' && deviceOf(call.arguments) != null
          ? (
              stdout: const <String>[],
              stderr: const <String>[],
              exitCode: Completer<int>().future,
            )
          : hung.respond!(call),
    );

    final run = startCarinaTest(
      ['test', 'integration', '--skip-ios', '--root', app.root],
      starter.call,
      signals.stream,
    );
    while (_indexOf(starter, 'test', phone) < 0) {
      await Future<void>.delayed(Duration.zero);
    }
    await Future<void>.delayed(Duration.zero);
    signals.add(ProcessSignal.sigint);

    expect(await run.code, 130);
    // Found by its argv, not by position: the kill walk spawns a `pgrep` of
    // its own.
    expect(
      starter.started[_indexOf(starter, 'test', phone)].killedWith,
      isNotNull,
    );
  });
}
