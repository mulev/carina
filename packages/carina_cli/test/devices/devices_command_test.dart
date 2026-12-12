import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/carina_command_runner.dart';
import 'package:carina_cli/src/devices/devices_command.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';
import '../helpers/sample_app.dart';

final String _devices = File(
  'test/devices/fixtures/devices.json',
).readAsStringSync();
final String _simctl = File(
  'test/devices/fixtures/simctl_devices.json',
).readAsStringSync();

/// A host that answers every tool the command asks.
RecordingProcessStarter _host({
  String? devices,
  List<String> avds = const ['Pixel_7_API_35'],
}) => RecordingProcessStarter(
  (call) => switch (call.executable) {
    'xcrun' => scriptedProcess(stdout: [_simctl]),
    'emulator' => scriptedProcess(stdout: [...avds, '']),
    _ => scriptedProcess(stdout: [devices ?? _devices]),
  },
);

Future<({int code, String out})> _runDevices(
  List<String> args,
  RecordingProcessStarter starter,
) async {
  final printed = StringBuffer();
  final runner = CommandRunner<int>('carina', 'test runner')
    ..argParser.addOption('root', defaultsTo: '.')
    ..addCommand(DevicesCommand(starter: starter.call));
  final code = await runZoned(
    () => runner.run(args),
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => printed.writeln(line),
    ),
  );
  return (code: code ?? 0, out: printed.toString());
}

void main() {
  test('the command is registered on the carina runner', () {
    expect(CarinaCommandRunner().commands.keys, contains('devices'));
  });

  test('prints one section per declared platform, and what it takes', () async {
    final app = copySampleApp();

    final run = await _runDevices(['devices', '--root', app.root], _host());

    expect(run.code, 0, reason: run.out);
    expect(run.out, contains('android'));
    expect(run.out, contains('ios'));
    // The physical device wins both tiers, over an emulator that is running
    // and a simulator that is booted.
    expect(run.out, contains('→ Pixel 8'));
    expect(run.out, contains("→ Mulev's iPhone"));
    expect(run.out, contains('physical device'));
    expect(run.out, contains('sdk gphone64 arm64'));
    expect(run.out, contains('simulator (shut down)'));
  });

  test('lists the AVDs on their own line', () async {
    final run = await _runDevices([
      'devices',
      '--root',
      copySampleApp().root,
    ], _host(avds: const ['Pixel_7_API_35', 'Tablet_API_34']));

    expect(run.out, contains('Pixel_7_API_35, Tablet_API_34'));
    expect(run.out, contains('--android-device'));
  });

  test('--platform narrows the listing to one platform', () async {
    final run = await _runDevices([
      'devices',
      '--root',
      copySampleApp().root,
      '--platform',
      'ios',
    ], _host());

    expect(run.code, 0, reason: run.out);
    expect(run.out, contains('ios'));
    expect(run.out, isNot(contains('Pixel 8')));
  });

  test('--json emits the documented shape and nothing else', () async {
    final run = await _runDevices([
      'devices',
      '--root',
      copySampleApp().root,
      '--json',
    ], _host());

    expect(run.code, 0, reason: run.out);
    final decoded = jsonDecode(run.out) as Map<String, dynamic>;
    expect(decoded.keys, containsAll(['android', 'ios', 'avds']));
    final android = decoded['android']! as Map<String, dynamic>;
    expect(android['taken'], '4A1B2C3D');
    final listed = (android['devices']! as List<dynamic>)
        .cast<Map<String, dynamic>>();
    expect(listed.first, {
      'id': '4A1B2C3D',
      'name': 'Pixel 8',
      'targetPlatform': 'android-arm64',
      'virtual': false,
      'running': true,
      'tier': 'physical',
    });
    expect(listed.last['tier'], 'running-virtual');
    expect(decoded['avds'], ['Pixel_7_API_35']);
    expect(
      ((decoded['ios']! as Map<String, dynamic>)['devices']! as List<dynamic>)
          .length,
      3,
    );
  });

  test('the listing boots nothing', () async {
    final starter = _host();

    await _runDevices(['devices', '--root', copySampleApp().root], starter);

    expect(starter.argv, isNot(contains(contains('bootstatus'))));
    expect(starter.argv, isNot(contains(contains('simctl boot'))));
    expect(starter.argv, isNot(contains(startsWith('emulator -avd'))));
  });

  test('a declared platform with no device fails the run', () async {
    final run = await _runDevices([
      'devices',
      '--root',
      copySampleApp().root,
    ], _host(devices: '[]'));

    expect(run.code, 1);
    expect(run.out, contains('✗'));
    expect(run.out, contains('no device'));
  });

  test('a scan that failed is an environment failure', () async {
    final starter = RecordingProcessStarter(
      (call) => scriptedProcess(
        stdout: call.executable == 'xcrun' ? [_simctl] : const [],
        stderr: const ['flutter is not installed'],
        exitCode: call.executable == 'xcrun' ? 0 : 1,
      ),
    );

    final run = await _runDevices([
      'devices',
      '--root',
      copySampleApp().root,
    ], starter);

    expect(run.code, 1);
    expect(run.out, contains('✗'));
  });

  test('a tree with no carina.yaml is a usage error', () async {
    final app = copySampleApp();
    File(app.carinaYaml).deleteSync();

    final run = await _runDevices(['devices', '--root', app.root], _host());

    expect(run.code, 2);
    expect(run.out, contains('no carina.yaml'));
  });

  test('a carina.yaml the schema rejects is a usage error', () async {
    final app = copySampleApp();
    editFile(app.carinaYaml, 'platforms: [ios, android]', 'platforms: [palm]');

    final run = await _runDevices(['devices', '--root', app.root], _host());

    expect(run.code, 2);
    expect(run.out, contains('platforms'));
  });

  test('a platform the app does not declare is a usage error', () async {
    final app = copySampleApp();
    editFile(app.carinaYaml, 'platforms: [ios, android]', 'platforms: [ios]');

    final run = await _runDevices([
      'devices',
      '--root',
      app.root,
      '--platform',
      'android',
    ], _host());

    expect(run.code, 2);
    expect(run.out, contains('declares ios'));
  });
}
