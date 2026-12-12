import 'dart:io';

import 'package:carina_shots/carina_shots.dart';
import 'package:flutter_test/flutter_test.dart';

/// One recorded host command.
typedef _Run = ({String executable, List<String> arguments});

/// Replays [replies] to the poll extension, in order, and records every
/// `done` the driver sends back.
class _ScriptedDevice {
  _ScriptedDevice(this.replies);

  final List<Map<String, dynamic>> replies;
  final List<Map<String, String>> done = [];
  int polls = 0;

  Future<Map<String, dynamic>> call(
    String method,
    Map<String, String> args,
  ) async {
    if (method == shotDoneExtension) {
      done.add(args);
      return {'ok': true};
    }
    polls++;
    return replies.isEmpty
        ? {shotStateKey: shotFinishedState}
        : replies.removeAt(0);
  }
}

Map<String, dynamic> _capture(String locale, String shot, String device) => {
  shotStateKey: shotCaptureState,
  shotLocaleKey: locale,
  shotIdKey: shot,
  shotDeviceKey: device,
};

void main() {
  late Directory buildRoot;
  late List<_Run> runs;

  setUp(() {
    buildRoot = Directory.systemTemp.createTempSync('carina_shots_build_');
    runs = [];
  });

  tearDown(() {
    if (buildRoot.existsSync()) buildRoot.deleteSync(recursive: true);
  });

  /// A host tool that succeeds, writing [bytes] the way the real one does.
  Future<ProcessResult> Function(String, List<String>) tool({
    int exitCode = 0,
    List<int>? stdoutBytes,
    bool writesFile = false,
  }) => (executable, arguments) async {
    runs.add((executable: executable, arguments: arguments));
    if (writesFile && exitCode == 0) {
      File(arguments.last).writeAsBytesSync([137, 80, 78, 71]);
    }
    return ProcessResult(1, exitCode, stdoutBytes ?? <int>[], 'tool said no');
  };

  Future<void> serve(
    _ScriptedDevice device, {
    required Future<ProcessResult> Function(String, List<String>) runProcess,
    String platform = 'ios',
  }) => serveShotCaptures(
    callExtension: device.call,
    device: 'iphone',
    platform: platform,
    udid: 'UDID-1',
    buildRoot: buildRoot.path,
    pollInterval: Duration.zero,
    runProcess: runProcess,
  );

  test('a ready poll photographs that shot, then answers done', () async {
    final device = _ScriptedDevice([_capture('en', 'S01', 'iphone')]);

    await serve(device, runProcess: tool(writesFile: true));

    expect(runs.single.executable, 'xcrun');
    expect(File('${buildRoot.path}/en/iphone/S01.png').existsSync(), isTrue);
    expect(device.done.single.containsKey(shotErrorKey), isFalse);
  });

  test('a not-ready poll photographs nothing and polls again', () async {
    final device = _ScriptedDevice([
      {shotStateKey: shotIdleState},
      {shotStateKey: shotIdleState},
    ]);

    await serve(device, runProcess: tool(writesFile: true));

    expect(runs, isEmpty);
    expect(device.polls, 3);
  });

  test('an Android capture writes the streamed stdout to the output', () async {
    final device = _ScriptedDevice([_capture('de', 'S02', 'iphone')]);

    await serve(
      device,
      platform: 'android',
      runProcess: tool(stdoutBytes: [137, 80, 78, 71, 13]),
    );

    expect(runs.single.executable, 'adb');
    expect(File('${buildRoot.path}/de/iphone/S02.png').readAsBytesSync(), [
      137,
      80,
      78,
      71,
      13,
    ]);
  });

  test('a non-zero capture exit answers done with the error', () async {
    final device = _ScriptedDevice([_capture('en', 'S01', 'iphone')]);

    await serve(device, runProcess: tool(exitCode: 1, writesFile: true));

    expect(device.done.single[shotErrorKey], contains('tool said no'));
    expect(File('${buildRoot.path}/en/iphone/S01.png').existsSync(), isFalse);
  });

  test('a tool that exits 0 without writing anything is a failure', () async {
    final device = _ScriptedDevice([_capture('en', 'S01', 'iphone')]);

    await serve(device, runProcess: tool());

    expect(device.done.single[shotErrorKey], contains('was not written'));
  });

  test(
    'a poll naming another profile fails rather than photographing',
    () async {
      final device = _ScriptedDevice([_capture('en', 'S01', 'ipad')]);

      await serve(device, runProcess: tool(writesFile: true));

      expect(runs, isEmpty);
      expect(device.done.single[shotErrorKey], contains('ipad'));
    },
  );

  test('a poll that throws is retried rather than ending the run', () async {
    var first = true;
    final device = _ScriptedDevice([_capture('en', 'S01', 'iphone')]);

    await serveShotCaptures(
      callExtension: (method, args) {
        if (first && method == shotPollExtension) {
          first = false;
          throw StateError('the app has not registered its extensions yet');
        }
        return device.call(method, args);
      },
      device: 'iphone',
      platform: 'ios',
      udid: 'UDID-1',
      buildRoot: buildRoot.path,
      pollInterval: Duration.zero,
      runProcess: tool(writesFile: true),
    );

    expect(runs, hasLength(1));
  });

  test('the loop returns when the device reports the run finished', () async {
    final device = _ScriptedDevice([
      {shotStateKey: shotFinishedState},
    ]);

    await serve(device, runProcess: tool(writesFile: true));

    expect(device.polls, 1);
    expect(runs, isEmpty);
  });
}
