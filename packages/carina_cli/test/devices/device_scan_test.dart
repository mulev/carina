import 'dart:io';

import 'package:carina_cli/src/devices/device_scan.dart';
import 'package:carina_cli/src/devices/simulator.dart';
import 'package:carina_cli/src/new/flutter_toolchain.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';

final String _devices = File(
  'test/devices/fixtures/devices.json',
).readAsStringSync();
final String _simctl = File(
  'test/devices/fixtures/simctl_devices.json',
).readAsStringSync();

/// A fake that answers `flutter devices` and `xcrun simctl` from the fixtures.
RecordingProcessStarter _host({int flutterExit = 0}) => RecordingProcessStarter(
  (call) => switch (call.executable) {
    'xcrun' => scriptedProcess(stdout: [_simctl]),
    _ => scriptedProcess(
      stdout: flutterExit == 0 ? [_devices] : const [],
      stderr: flutterExit == 0 ? const [] : const ['no devices for you'],
      exitCode: flutterExit,
    ),
  },
);

List<RecordedStart> _flutterCalls(RecordingProcessStarter starter) => [
  for (final call in starter.calls)
    if (call.executable.endsWith('flutter')) call,
];

void main() {
  test('asks only for attached devices, from the app root', () async {
    final starter = _host();

    await DeviceScan(starter: starter.call).attached(appRoot: '/tmp/app');

    final call = _flutterCalls(starter).single;
    expect(call.executable, 'flutter');
    expect(call.arguments, [
      'devices',
      '--machine',
      '--device-connection=attached',
    ]);
    expect(call.workingDirectory, '/tmp/app');
  });

  test('scans once however often it is asked', () async {
    final starter = _host();
    final scan = DeviceScan(starter: starter.call);

    final first = await scan.attached(appRoot: '/tmp/app');
    final second = await scan.attached(appRoot: '/tmp/app');

    expect(_flutterCalls(starter), hasLength(1));
    expect(identical(first, second), isTrue);
  });

  test('invalidate makes the next call scan again', () async {
    final starter = _host();
    final scan = DeviceScan(starter: starter.call);

    await scan.attached(appRoot: '/tmp/app');
    scan.invalidate();
    await scan.attached(appRoot: '/tmp/app');

    expect(_flutterCalls(starter), hasLength(2));
  });

  test('a flutter devices that failed is a toolchain failure', () async {
    final scan = DeviceScan(starter: _host(flutterExit: 3).call);

    await expectLater(
      scan.attached(appRoot: '/tmp/app'),
      throwsA(
        isA<ToolchainFailure>()
            .having((e) => e.step, 'step', contains('flutter devices'))
            .having((e) => e.exitCode, 'exitCode', 3)
            .having((e) => e.stderr, 'stderr', contains('no devices for you')),
      ),
    );
  });

  test('a listed simulator takes its run state from simctl', () async {
    final found = await DeviceScan(
      starter: _host().call,
    ).attached(appRoot: '/tmp/app');
    final byId = {for (final device in found) device.id: device};

    expect(byId['B1C2D3E4-1111-2222-3333-444455556666']!.isRunning, isTrue);
    expect(byId['A9B8C7D6-9999-8888-7777-666655554444']!.isRunning, isFalse);
  });

  test('an injected simulator control is the one that is asked', () async {
    final scanner = _host();
    final xcode = _host();

    final found = await DeviceScan(
      starter: scanner.call,
      simulators: SimulatorControl(starter: xcode.call),
    ).attached(appRoot: '/tmp/app');

    expect(scanner.argv, isNot(contains(contains('xcrun'))));
    expect(xcode.argv, ['xcrun simctl list devices --json']);
    final byId = {for (final device in found) device.id: device};
    expect(byId['B1C2D3E4-1111-2222-3333-444455556666']!.isRunning, isTrue);
  });
}
