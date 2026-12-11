import 'package:carina_cli/src/devices/device.dart';
import 'package:carina_cli/src/testing/integration_targets.dart';
import 'package:test/test.dart';

Device _device(
  String id, {
  required String platform,
  String? name,
  bool virtual = false,
  bool running = true,
}) => Device(
  id: id,
  name: name ?? id,
  targetPlatform: platform,
  isVirtual: virtual,
  isRunning: running,
);

void main() {
  const both = {'android', 'ios'};

  test('a physical phone beats a running emulator', () {
    // Fablum preferred the booted virtual device; the epic reverses the top
    // tier, because attaching a phone must not move coverage off it.
    final resolved = resolveIntegrationTargets(
      declared: both,
      attached: [
        _device('emulator-5554', platform: 'android-arm64', virtual: true),
        _device('PHONE1', platform: 'android-arm64', name: 'Pixel 8'),
      ],
      interactive: false,
      skipIos: true,
    );

    expect(resolved.targets.map((target) => target.deviceId), ['PHONE1']);
    expect(resolved.targets.single.label, 'Android — Pixel 8');
  });

  test('a booted simulator beats a shut-down one', () {
    final resolved = resolveIntegrationTargets(
      declared: both,
      attached: [
        _device('SIMDOWN', platform: 'ios', virtual: true, running: false),
        _device('SIMUP', platform: 'ios', virtual: true),
      ],
      interactive: false,
      skipAndroid: true,
    );

    expect(resolved.targets.map((target) => target.deviceId), ['SIMUP']);
  });

  test('--all-devices takes every declared platform device', () {
    final resolved = resolveIntegrationTargets(
      declared: both,
      attached: [
        _device('AND1', platform: 'android-arm64'),
        _device('AND2', platform: 'android-x64', virtual: true),
        _device('IOS1', platform: 'ios', virtual: true),
      ],
      interactive: false,
      allDevices: true,
    );

    expect(resolved.targets.map((target) => target.deviceId), [
      'AND1',
      'AND2',
      'IOS1',
    ]);
    expect(resolved.skips, isEmpty);
  });

  test('--all-devices ignores a platform the app does not declare', () {
    final resolved = resolveIntegrationTargets(
      declared: const {'android'},
      attached: [
        _device('AND1', platform: 'android-arm64'),
        _device('IOS1', platform: 'ios', virtual: true),
      ],
      interactive: false,
      allDevices: true,
    );

    expect(resolved.targets.map((target) => target.deviceId), ['AND1']);
    expect(resolved.skips, isEmpty);
  });

  test('a declared platform with no device fails the run', () {
    final resolved = resolveIntegrationTargets(
      declared: both,
      attached: [_device('AND1', platform: 'android-arm64')],
      interactive: false,
    );

    expect(resolved.targets.map((target) => target.platform), ['android']);
    final skip = resolved.skips.single;
    expect(skip.isFailure, isTrue);
    expect(skip.label, 'iOS');
    expect(skip.reason, contains(iosSkipFix));
  });

  test('--skip-ios is the caller\'s decision and is not a failure', () {
    final resolved = resolveIntegrationTargets(
      declared: both,
      attached: [
        _device('AND1', platform: 'android-arm64'),
        _device('IOS1', platform: 'ios', virtual: true),
      ],
      interactive: false,
      skipIos: true,
    );

    expect(resolved.targets.map((target) => target.platform), ['android']);
    expect(resolved.skips.single.isFailure, isFalse);
    expect(resolved.skips.single.label, 'iOS');
  });

  test('--device is repeatable and keeps the order named', () {
    final resolved = resolveIntegrationTargets(
      declared: both,
      attached: [
        _device('AND1', platform: 'android-arm64'),
        _device('AND2', platform: 'android-arm64'),
        _device('AND3', platform: 'android-arm64'),
      ],
      interactive: false,
      pinned: const ['AND3', 'AND1'],
      skipIos: true,
    );

    expect(resolved.targets.map((target) => target.deviceId), ['AND3', 'AND1']);
  });

  test('--device naming an absent id is the environment failing', () {
    final resolved = resolveIntegrationTargets(
      declared: const {'android'},
      attached: [_device('AND1', platform: 'android-arm64')],
      interactive: false,
      pinned: const ['AND9'],
    );

    expect(resolved.targets, isEmpty);
    expect(resolved.skips.single.isFailure, isTrue);
    expect(resolved.skips.single.reason, contains('AND9'));
    expect(resolved.skips.single.reason, contains(androidSkipFix));
  });

  test('--device naming only an Android phone still reports iOS', () {
    final resolved = resolveIntegrationTargets(
      declared: both,
      attached: [
        _device('PHONE1', platform: 'android-arm64'),
        _device('IOS1', platform: 'ios', virtual: true),
      ],
      interactive: false,
      pinned: const ['PHONE1'],
    );

    expect(resolved.targets.map((target) => target.deviceId), ['PHONE1']);
    final skip = resolved.skips.single;
    expect(skip.label, 'iOS');
    expect(skip.isFailure, isTrue);
    // PHONE1 is attached — it is simply not an iOS device, and a reason that
    // says otherwise sends its reader to check a cable.
    expect(skip.reason, contains('none of PHONE1 is an attached iOS device'));
  });

  test('--android-device naming an absent id names it', () {
    final resolved = resolveIntegrationTargets(
      declared: const {'android'},
      attached: [_device('AND1', platform: 'android-arm64')],
      interactive: false,
      androidDevice: 'AND9',
    );

    expect(resolved.targets, isEmpty);
    expect(resolved.skips.single.reason, contains('AND9'));
  });

  test('an undeclared platform yields neither target nor verdict', () {
    final resolved = resolveIntegrationTargets(
      declared: const {'android'},
      attached: [_device('AND1', platform: 'android-arm64')],
      interactive: false,
    );

    expect(resolved.targets, hasLength(1));
    expect(resolved.skips, isEmpty);
  });

  test('a target carries the boot state the suite reads', () {
    final resolved = resolveIntegrationTargets(
      declared: const {'ios'},
      attached: [
        _device('SIMDOWN', platform: 'ios', virtual: true, running: false),
      ],
      interactive: false,
    );

    final target = resolved.targets.single;
    expect(target.isVirtual, isTrue);
    expect(target.isRunning, isFalse);
  });
}
