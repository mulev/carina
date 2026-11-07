import 'dart:io';

import 'package:carina_cli/src/devices/emulator.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';

const _avd = 'Pixel_7_API_35';
const _fresh = 'emulator-5556';

/// A fake Android SDK.
///
/// [attached] is what `adb devices` reports before the spawn; once
/// `emulator -avd` has run, [appears] joins it. [bootsAfter] is how many
/// `getprop` polls answer something other than `1` first.
RecordingProcessStarter _android({
  List<String> avds = const [_avd],
  List<String> attached = const [],
  String? appears = _fresh,
  int bootsAfter = 1,
}) {
  var spawned = false;
  var polls = 0;
  return RecordingProcessStarter((call) {
    if (call.executable == 'emulator') {
      if (call.arguments.contains('-list-avds')) {
        return scriptedProcess(stdout: [...avds, '']);
      }
      spawned = true;
      return scriptedProcess();
    }
    if (call.arguments.last == 'devices') {
      final serials = [...attached, if (spawned && appears != null) appears];
      return scriptedProcess(
        stdout: [
          'List of devices attached',
          for (final serial in serials) '$serial\tdevice',
        ],
      );
    }
    if (call.arguments.contains('getprop')) {
      polls++;
      return scriptedProcess(stdout: [polls > bootsAfter ? '1' : '']);
    }
    return scriptedProcess();
  });
}

EmulatorControl _control(RecordingProcessStarter starter) => EmulatorControl(
  starter: starter.call,
  bootTimeout: const Duration(milliseconds: 300),
  poll: const Duration(milliseconds: 1),
);

void main() {
  test('lists every AVD, one per line', () async {
    final starter = _android(avds: const ['Pixel_7_API_35', ' Pixel_8_API_36']);

    expect(await _control(starter).avdNames(), [
      'Pixel_7_API_35',
      'Pixel_8_API_36',
    ]);
    expect(starter.argv, ['emulator -list-avds']);
  });

  test('a machine with no Android SDK lists nothing', () async {
    final starter = RecordingProcessStarter(
      (call) => throw ProcessException(
        call.executable,
        call.arguments,
        'No such file or directory',
        2,
      ),
    );

    expect(await _control(starter).avdNames(), isEmpty);
  });

  test('an attached serial is used as it is', () async {
    final starter = _android(attached: const ['emulator-5554']);
    final emulators = _control(starter);

    expect(await emulators.ensureRunning('emulator-5554'), isTrue);

    expect(emulators.serialFor('emulator-5554'), 'emulator-5554');
    expect(starter.argv, isNot(contains(startsWith('emulator -avd'))));
  });

  test('an AVD is started, waited for, and reported by serial', () async {
    final starter = _android(bootsAfter: 2);
    final emulators = _control(starter);

    expect(await emulators.ensureRunning(_avd), isTrue);

    expect(emulators.serialFor(_avd), _fresh);
    final argv = starter.argv;
    expect(argv, contains('emulator -avd $_avd'));
    expect(argv, contains('adb -s $_fresh wait-for-device'));
    expect(argv, contains('adb -s $_fresh shell getprop sys.boot_completed'));
    expect(
      argv.indexOf('emulator -avd $_avd'),
      lessThan(argv.indexOf('adb -s $_fresh wait-for-device')),
      reason: 'the serial can only be waited for once the AVD has started',
    );
    expect(
      argv.indexOf('adb -s $_fresh wait-for-device'),
      lessThan(argv.indexOf('adb -s $_fresh shell getprop sys.boot_completed')),
      reason: 'a device that is not attached yet has no properties to read',
    );
  });

  test('an id that is neither attached nor an AVD starts nothing', () async {
    final starter = _android();

    expect(await _control(starter).ensureRunning('emulator-9999'), isFalse);

    expect(starter.argv, isNot(contains(startsWith('emulator -avd'))));
  });

  test('an AVD that never appears gives up at the deadline', () async {
    final starter = _android(appears: null);

    expect(await _control(starter).ensureRunning(_avd), isFalse);
  });

  test('a boot that never completes gives up at the deadline', () async {
    final starter = _android(bootsAfter: 100000);
    final emulators = _control(starter);

    expect(await emulators.ensureRunning(_avd), isFalse);
    expect(emulators.serialFor(_avd), isNull);
  });
}
