import 'dart:io';

import 'package:carina_cli/src/devices/simulator.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';

const _booted = 'B1C2D3E4-1111-2222-3333-444455556666';
const _shutDown = 'A9B8C7D6-9999-8888-7777-666655554444';

final String _snapshot = File(
  'test/devices/fixtures/simctl_devices.json',
).readAsStringSync();

/// The same snapshot with every simulator shut down.
final String _allShutDown = _snapshot.replaceAll('"Booted"', '"Shutdown"');

/// A fake `xcrun simctl`.
///
/// [listings] is one payload per `list devices` call, the last one repeating,
/// which is how a run that shuts a simulator down sees the state change.
RecordingProcessStarter _simctl({
  List<String>? listings,
  int listExit = 0,
  int bootstatusExit = 0,
  int shutdownExit = 0,
}) {
  final payloads = listings ?? [_snapshot];
  var reads = 0;
  return RecordingProcessStarter((call) {
    final sub = call.arguments.length > 1 ? call.arguments[1] : '';
    if (sub == 'list') {
      final payload =
          payloads[reads < payloads.length ? reads : payloads.length - 1];
      reads++;
      return scriptedProcess(stdout: [payload], exitCode: listExit);
    }
    return scriptedProcess(
      exitCode: switch (sub) {
        'bootstatus' => bootstatusExit,
        'shutdown' => shutdownExit,
        _ => 0,
      },
    );
  });
}

List<String> _snapshotCalls(RecordingProcessStarter starter) => [
  for (final line in starter.argv)
    if (line.contains('simctl list')) line,
];

void main() {
  test('reads the snapshot once, however often it is asked', () async {
    final starter = _simctl();
    final simulators = SimulatorControl(starter: starter.call);

    expect(await simulators.booted(), {_booted});
    expect(await simulators.isSimulator(_shutDown), isTrue);

    expect(_snapshotCalls(starter), ['xcrun simctl list devices --json']);
  });

  test('lists the available simulators, shut down ones included', () async {
    final starter = _simctl(listings: [_allShutDown]);
    final simulators = SimulatorControl(starter: starter.call);

    final available = await simulators.available();

    expect(available.map((entry) => entry.udid), [_booted, _shutDown]);
    expect(available.map((entry) => entry.name), [
      'iPhone 16 Pro',
      'iPhone 16',
    ]);
  });

  test('available is empty on a host without Xcode', () async {
    final starter = _simctl(listExit: 1);
    final simulators = SimulatorControl(starter: starter.call);

    expect(await simulators.available(), isEmpty);
  });

  test('never re-boots a simulator that is already up', () async {
    final starter = _simctl();

    final ready = await SimulatorControl(
      starter: starter.call,
    ).ensureBooted(_booted);

    expect(ready, isTrue);
    expect(starter.argv, isNot(contains(contains('bootstatus'))));
  });

  test('boots a shut-down simulator and waits for it', () async {
    final starter = _simctl();
    final simulators = SimulatorControl(starter: starter.call);

    expect(await simulators.ensureBooted(_shutDown), isTrue);

    expect(starter.argv, contains('xcrun simctl bootstatus $_shutDown -b'));
    expect(await simulators.booted(), {_booted, _shutDown});
  });

  test('a simulator that will not boot is a false, not a throw', () async {
    final starter = _simctl(bootstatusExit: 1);
    final simulators = SimulatorControl(starter: starter.call);

    expect(await simulators.ensureBooted(_shutDown), isFalse);
    expect(await simulators.booted(), {_booted});
  });

  test('an id simctl does not know is left alone', () async {
    final starter = _simctl();
    final simulators = SimulatorControl(starter: starter.call);

    expect(await simulators.ensureBooted('00008130-001A2B3C'), isTrue);
    expect(await simulators.isSimulator('00008130-001A2B3C'), isFalse);
    expect(starter.argv, isNot(contains(contains('bootstatus'))));
  });

  test('shutdown issues the command and drops the udid', () async {
    final starter = _simctl();
    final simulators = SimulatorControl(starter: starter.call);
    await simulators.booted();

    expect(await simulators.shutdown(_booted), isTrue);

    expect(starter.argv, contains('xcrun simctl shutdown $_booted'));
    expect(await simulators.booted(), isEmpty);
  });

  test('a shutdown simctl refused reports false', () async {
    final simulators = SimulatorControl(starter: _simctl(shutdownExit: 1).call);

    expect(await simulators.shutdown(_booted), isFalse);
  });

  test('a host without Xcode has no simulators and boots none', () async {
    final starter = RecordingProcessStarter(
      (call) => throw ProcessException(
        call.executable,
        call.arguments,
        'No such file or directory',
        2,
      ),
    );
    final simulators = SimulatorControl(starter: starter.call);

    expect(await simulators.booted(), isEmpty);
    expect(await simulators.ensureBooted(_shutDown), isTrue);
    expect(starter.argv, isNot(contains(contains('bootstatus'))));
  });

  test('restore shuts down what carina booted', () async {
    final starter = _simctl();
    final simulators = SimulatorControl(starter: starter.call);
    await simulators.ensureBooted(_shutDown);

    await simulators.restore();

    expect(starter.argv, contains('xcrun simctl shutdown $_shutDown'));
    expect(starter.argv, isNot(contains('xcrun simctl shutdown $_booted')));
  });

  test('restore re-boots a simulator xcodebuild tore down', () async {
    final starter = _simctl(listings: [_snapshot, _allShutDown]);
    final simulators = SimulatorControl(starter: starter.call);
    await simulators.booted();

    await simulators.restore();

    expect(starter.argv, contains('xcrun simctl boot $_booted'));
    expect(starter.argv, contains('xcrun simctl bootstatus $_booted -b'));
  });

  test('restore leaves a pre-booted simulator that is still up', () async {
    final starter = _simctl();
    final simulators = SimulatorControl(starter: starter.call);
    await simulators.booted();

    await simulators.restore();

    expect(starter.argv, isNot(contains(contains('simctl boot'))));
    expect(starter.argv, isNot(contains(contains('simctl shutdown'))));
  });
}
