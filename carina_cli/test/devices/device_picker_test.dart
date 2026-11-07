import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/devices/device.dart';
import 'package:carina_cli/src/devices/device_picker.dart';
import 'package:carina_cli/src/devices/simulator.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';

const _shutDown = 'A9B8C7D6-9999-8888-7777-666655554444';

final String _snapshot = File(
  'test/devices/fixtures/simctl_devices.json',
).readAsStringSync();

Device _device(
  String id, {
  bool virtual = false,
  bool running = true,
  String platform = 'ios',
}) => Device(
  id: id,
  name: 'device $id',
  targetPlatform: platform,
  isVirtual: virtual,
  isRunning: running,
);

/// Runs [body] with everything it printed captured.
({T value, String out}) _captured<T>(T Function() body) {
  final printed = StringBuffer();
  final value = runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => printed.writeln(line),
    ),
  );
  return (value: value, out: printed.toString());
}

void main() {
  test('a physical device beats a booted simulator listed first', () {
    final ordered = orderCandidates([
      _device('sim', virtual: true),
      _device('phone'),
    ]);

    expect(ordered.map((device) => device.id), ['phone', 'sim']);
  });

  test('a booted virtual device beats a shut-down one', () {
    final ordered = orderCandidates([
      _device('down', virtual: true, running: false),
      _device('up-1', virtual: true),
      _device('up-2', virtual: true),
    ]);

    expect(ordered.map((device) => device.id), ['up-1', 'up-2', 'down']);
  });

  test('each tier names itself the way the listing reports it', () {
    expect(deviceTier(_device('phone')), 'physical');
    expect(deviceTier(_device('up', virtual: true)), 'running-virtual');
    expect(
      deviceTier(_device('down', virtual: true, running: false)),
      'stopped-virtual',
    );
  });

  test('a device describes itself by name, id and kind', () {
    expect(describeDevice(_device('phone')), 'device phone • phone • physical');
    expect(
      describeDevice(_device('sim', virtual: true)),
      contains('simulator (booted)'),
    );
    expect(
      describeDevice(_device('sim', virtual: true, running: false)),
      contains('simulator (shut down)'),
    );
    expect(
      describeDevice(_device('avd', virtual: true, platform: 'android-arm64')),
      contains('emulator (running)'),
    );
  });

  test('one candidate is taken without a word', () {
    for (final interactive in const [true, false]) {
      final run = _captured(
        () => pickDevice([_device('only')], interactive: interactive),
      );

      expect(run.value!.id, 'only');
      expect(run.out, isEmpty);
    }
  });

  test('an explicit id skips the ordering entirely', () {
    final taken = pickDevice(
      [_device('phone'), _device('sim', virtual: true, running: false)],
      explicitId: 'sim',
      interactive: false,
    );

    expect(taken!.id, 'sim');
  });

  test('an explicit id nothing matches is null', () {
    final taken = pickDevice(
      [_device('phone')],
      explicitId: 'nope',
      interactive: false,
    );

    expect(taken, isNull);
  });

  test('no candidates at all is null', () {
    expect(pickDevice(const [], interactive: true), isNull);
  });

  test('without a terminal the first of the list is taken', () {
    final run = _captured(
      () => pickDevice([
        _device('sim', virtual: true),
        _device('phone-1'),
        _device('phone-2'),
      ], interactive: false),
    );

    expect(run.value!.id, 'phone-1');
    expect(run.out, contains('Multiple devices found'));
    expect(run.out, contains('No terminal to ask on'));
  });

  test('the prompt keeps asking until the answer is in range', () {
    final answers = ['9', 'abc', '2'];
    final asked = <String>[];

    final run = _captured(
      () => pickDevice(
        [_device('phone-1'), _device('phone-2')],
        interactive: true,
        ask: (question) {
          asked.add(question);
          return answers.removeAt(0);
        },
      ),
    );

    expect(asked, hasLength(3));
    expect(asked.first, contains('[1-2]'));
    expect(run.value!.id, 'phone-2');
  });

  test('an EOF at the prompt takes the first rather than looping', () {
    final run = _captured(
      () => pickDevice(
        [_device('phone-1'), _device('phone-2')],
        interactive: true,
        ask: (_) => null,
      ),
    );

    expect(run.value!.id, 'phone-1');
  });

  test('the tty probe answers without throwing', () {
    expect(hasTty(), isA<bool>());
  });

  test('the picked simulator is booted before the build starts', () async {
    final starter = RecordingProcessStarter(
      (call) => scriptedProcess(
        stdout: call.arguments.contains('list') ? [_snapshot] : const [],
      ),
    );
    final simulators = SimulatorControl(starter: starter.call);
    final taken = pickDevice([
      _device(_shutDown, virtual: true, running: false),
    ], interactive: false)!;

    expect(await simulators.ensureBooted(taken.id), isTrue);
    await starter.call('flutter', ['test', '-d', taken.id]);

    // The index, not the presence: booting after the build is the bug this
    // assertion exists for, and a presence check is green on it.
    expect(
      starter.argv.indexWhere((line) => line.contains('bootstatus')),
      lessThan(
        starter.argv.indexWhere((line) => line.contains('flutter test')),
      ),
    );
  });

  test('a simulator that will not boot spends no build', () async {
    final starter = RecordingProcessStarter(
      (call) => scriptedProcess(
        stdout: call.arguments.contains('list') ? [_snapshot] : const [],
        exitCode: call.arguments.contains('bootstatus') ? 1 : 0,
      ),
    );
    final simulators = SimulatorControl(starter: starter.call);
    final taken = pickDevice([
      _device(_shutDown, virtual: true, running: false),
    ], interactive: false)!;

    if (await simulators.ensureBooted(taken.id)) {
      await starter.call('flutter', ['test', '-d', taken.id]);
    }

    expect(starter.argv, isNot(contains(contains('flutter test'))));
  });
}
