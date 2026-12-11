import 'dart:io';

import 'package:carina_cli/src/devices/device.dart';
import 'package:test/test.dart';

final String _payload = File(
  'test/devices/fixtures/devices.json',
).readAsStringSync();

void main() {
  test('drops the desktop and web rows', () {
    final found = parseMachineDevices(_payload);

    expect(found.map((device) => device.id), isNot(contains('macos')));
    expect(found.map((device) => device.id), isNot(contains('chrome')));
  });

  test('keeps the mobile rows in payload order', () {
    final found = parseMachineDevices(_payload);

    expect(found.map((device) => device.id), [
      '4A1B2C3D',
      'emulator-5554',
      '00008130-001A2B3C4D5E6F70',
      'B1C2D3E4-1111-2222-3333-444455556666',
      'A9B8C7D6-9999-8888-7777-666655554444',
    ]);
    expect(found.map((device) => deviceFamily(device.targetPlatform)), [
      'android',
      'android',
      'ios',
      'ios',
      'ios',
    ]);
    expect(found.first.name, 'Pixel 8');
  });

  test('answers null for every platform no carina suite runs on', () {
    for (final platform in const [
      'flutter-tester',
      'fuchsia-arm64',
      'linux-x64',
      'windows-x64',
      'darwin-arm64',
      'web-javascript',
      '',
    ]) {
      expect(deviceFamily(platform), isNull, reason: platform);
    }
  });

  test('reads isVirtual from the emulator field', () {
    final found = parseMachineDevices(_payload);
    final byId = {for (final device in found) device.id: device};

    expect(byId['emulator-5554']!.isVirtual, isTrue);
    expect(byId['B1C2D3E4-1111-2222-3333-444455556666']!.isVirtual, isTrue);
    expect(byId['4A1B2C3D']!.isVirtual, isFalse);
    expect(byId['00008130-001A2B3C4D5E6F70']!.isVirtual, isFalse);
  });

  test('a simulator outside the booted set is not running', () {
    final found = parseMachineDevices(
      _payload,
      bootedSimulators: const {'B1C2D3E4-1111-2222-3333-444455556666'},
    );
    final byId = {for (final device in found) device.id: device};

    expect(byId['B1C2D3E4-1111-2222-3333-444455556666']!.isRunning, isTrue);
    expect(byId['A9B8C7D6-9999-8888-7777-666655554444']!.isRunning, isFalse);
  });

  test('a physical device and a listed emulator are always running', () {
    final found = parseMachineDevices(_payload);
    final byId = {for (final device in found) device.id: device};

    expect(byId['4A1B2C3D']!.isRunning, isTrue);
    expect(byId['emulator-5554']!.isRunning, isTrue);
    expect(byId['00008130-001A2B3C4D5E6F70']!.isRunning, isTrue);
  });

  test('an empty payload is an empty list, not a throw', () {
    expect(parseMachineDevices('[]'), isEmpty);
  });
}
