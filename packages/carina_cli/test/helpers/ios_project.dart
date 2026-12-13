import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:test/test.dart';

import 'recording_process_starter.dart';

/// The simulator the iOS fixtures list unless a case says otherwise.
const iosSimulator = 'B1C2D3E4-0000-0000-0000-000000000001';

/// One `flutter devices --machine` row.
Map<String, Object?> deviceRow({
  required String id,
  required bool emulator,
  String platform = 'ios',
}) => {
  'id': id,
  'name': emulator ? 'iPhone 16 Pro' : 'Mike iPhone',
  'targetPlatform': platform,
  'emulator': emulator,
};

/// A host answering every tool the iOS branch runs.
///
/// [states] is read live, so a case can have `xcodebuild` tear its simulator
/// down through [spy] the way the real one does.
RecordingProcessStarter iosHost({
  List<Map<String, Object?>> devices = const [],
  Map<String, String> states = const {},
  bool xcrun = true,
  int bootstatus = 0,
  int shutdown = 0,
  int scan = 0,
  int build = 0,
  int xcodebuild = 0,
  void Function(RecordedStart call)? spy,
}) => RecordingProcessStarter((call) {
  spy?.call(call);
  if (call.executable == 'xcrun') {
    if (call.arguments.first == '--find') {
      return scriptedProcess(exitCode: xcrun ? 0 : 1);
    }
    return switch (call.arguments[1]) {
      'list' => scriptedProcess(
        stdout: [
          jsonEncode({
            'devices': {
              'com.apple.CoreSimulator.SimRuntime.iOS-18-0': [
                for (final entry in states.entries)
                  {'udid': entry.key, 'state': entry.value},
              ],
            },
          }),
        ],
      ),
      'bootstatus' => scriptedProcess(exitCode: bootstatus),
      _ => scriptedProcess(exitCode: shutdown),
    };
  }
  if (call.arguments.first == 'devices') {
    return scriptedProcess(
      stderr: const ['Unable to list devices'],
      stdout: [jsonEncode(devices)],
      exitCode: scan,
    );
  }
  if (call.arguments.first == 'build') return scriptedProcess(exitCode: build);
  return scriptedProcess(exitCode: xcodebuild);
});

/// An empty temp app root, removed when the test ends.
TargetApp iosApp() {
  final root = Directory.systemTemp.createTempSync('carina_xctest_');
  addTearDown(() => root.deleteSync(recursive: true));
  return TargetApp.at(root.path);
}
