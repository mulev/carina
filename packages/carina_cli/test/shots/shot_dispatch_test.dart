import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/shots/shot_device_scan.dart';
import 'package:carina_cli/src/shots/shot_dispatch.dart';
import 'package:test/test.dart';

/// The dispatcher on its own: no device, no capture, just the branching, the
/// per-profile logs and the order the transcript comes out in.
void main() {
  late RunLog log;

  setUp(() {
    final root = Directory.systemTemp.createTempSync('carina_shot_dispatch_');
    addTearDown(() {
      if (root.existsSync()) root.deleteSync(recursive: true);
    });
    log = RunLog.create(appRoot: root.path, kind: 'shots');
  });

  ResolvedProfile profile(String key, String platform) =>
      (key: key, deviceId: '$key-device', platform: platform);

  final twoPlatforms = [
    profile('iphone', 'ios'),
    profile('ipad', 'ios'),
    profile('android', 'android'),
  ];

  String logOf(String key) =>
      File('${log.directory.path}/${key}_summary.log').readAsStringSync();

  /// Runs [body] with its prints swallowed, so a case that only checks the
  /// logs leaves the test transcript alone.
  Future<T> quietly<T>(Future<T> Function() body) => runZoned(
    body,
    zoneSpecification: ZoneSpecification(print: (self, parent, zone, line) {}),
  );

  test('--parallel forks one branch per platform, not per profile', () async {
    final started = <String>[];
    final gates = {
      for (final resolved in twoPlatforms) resolved.key: Completer<void>(),
    };

    final dispatched = dispatchShotProfiles(
      twoPlatforms,
      parallel: true,
      log: log,
      capture: (resolved) async {
        started.add(resolved.key);
        await gates[resolved.key]!.future;
        return true;
      },
    );

    await pumpEventQueue();
    expect(started, [
      'iphone',
      'android',
    ], reason: 'ipad shares the iOS build directory with iphone');

    gates['iphone']!.complete();
    await pumpEventQueue();
    expect(started, ['iphone', 'android', 'ipad']);

    gates['ipad']!.complete();
    gates['android']!.complete();
    expect(await dispatched, isTrue);
  });

  test('without --parallel nothing overlaps at all', () async {
    final started = <String>[];
    final gates = {
      for (final resolved in twoPlatforms) resolved.key: Completer<void>(),
    };

    final dispatched = dispatchShotProfiles(
      twoPlatforms,
      parallel: false,
      log: log,
      capture: (resolved) async {
        started.add(resolved.key);
        await gates[resolved.key]!.future;
        return true;
      },
    );

    await pumpEventQueue();
    expect(started, ['iphone']);

    for (final resolved in twoPlatforms) {
      gates[resolved.key]!.complete();
      await pumpEventQueue();
    }
    expect(started, ['iphone', 'ipad', 'android']);
    expect(await dispatched, isTrue);
  });

  test('every profile writes its own summary log, run in sequence', () async {
    await quietly(
      () => dispatchShotProfiles(
        twoPlatforms,
        parallel: false,
        log: log,
        capture: (resolved) async {
          print('${resolved.key}: copied 2 PNG(s)');
          return true;
        },
      ),
    );

    expect(logOf('iphone'), 'iphone: copied 2 PNG(s)\n');
    expect(logOf('ipad'), 'ipad: copied 2 PNG(s)\n');
    expect(logOf('android'), 'android: copied 2 PNG(s)\n');
  });

  test('every profile writes its own summary log, run in parallel', () async {
    await quietly(
      () => dispatchShotProfiles(
        twoPlatforms,
        parallel: true,
        log: log,
        capture: (resolved) async {
          print('${resolved.key}: copied 2 PNG(s)');
          return true;
        },
      ),
    );

    expect(logOf('iphone'), 'iphone: copied 2 PNG(s)\n');
    expect(logOf('android'), 'android: copied 2 PNG(s)\n');
  });

  test('the sequential path prints a profile as it runs', () async {
    final printed = <String>[];
    final gate = Completer<void>();

    final dispatched = runZoned(
      () => dispatchShotProfiles(
        twoPlatforms,
        parallel: false,
        log: log,
        capture: (resolved) async {
          print('${resolved.key}: working');
          if (resolved.key == 'iphone') await gate.future;
          return true;
        },
      ),
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => printed.add(line),
      ),
    );

    await pumpEventQueue();
    expect(printed, ['iphone: working']);

    gate.complete();
    await dispatched;
    expect(printed, ['iphone: working', 'ipad: working', 'android: working']);
  });

  test('the parallel path holds every line back, then replays in '
      'contract order', () async {
    final printed = <String>[];
    final gates = {
      for (final resolved in twoPlatforms) resolved.key: Completer<void>(),
    };

    final dispatched = runZoned(
      () => dispatchShotProfiles(
        twoPlatforms,
        parallel: true,
        log: log,
        capture: (resolved) async {
          print('${resolved.key}: working');
          await gates[resolved.key]!.future;
          return true;
        },
      ),
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => printed.add(line),
      ),
    );

    await pumpEventQueue();
    expect(printed, isEmpty, reason: 'a branch tears another branch\'s lines');

    // The Android branch finishes first; the transcript still reads in the
    // contract's own order.
    gates['android']!.complete();
    await pumpEventQueue();
    expect(printed, isEmpty);

    gates['iphone']!.complete();
    await pumpEventQueue();
    gates['ipad']!.complete();
    await dispatched;

    expect(printed, ['iphone: working', 'ipad: working', 'android: working']);
  });

  test('a failing profile does not stop the ones behind it', () async {
    final captured = <String>[];

    final passed = await dispatchShotProfiles(
      twoPlatforms,
      parallel: false,
      log: log,
      capture: (resolved) async {
        captured.add(resolved.key);
        return resolved.key != 'iphone';
      },
    );

    expect(passed, isFalse);
    expect(captured, ['iphone', 'ipad', 'android']);
  });
}
