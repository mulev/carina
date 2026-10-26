import 'dart:io';

import '../new/flutter_toolchain.dart';

/// Fixes the device's status bar at the values a store listing shows.
///
/// 9:41, full battery, full signal: the same clock every vendor's marketing
/// shot carries, so a listing's screens do not disagree with each other.
/// Throws [ToolchainFailure] when the device refuses, because a frozen status
/// bar is the difference between a usable screenshot and a reshoot.
Future<void> freezeStatusBar({
  required String platform,
  required String udid,
  ProcessRunner run = Process.run,
}) async {
  if (platform == 'ios') {
    await _step(run, 'xcrun', [
      'simctl',
      'status_bar',
      udid,
      'override',
      '--time',
      '9:41',
      '--dataNetwork',
      'wifi',
      '--wifiMode',
      'active',
      '--wifiBars',
      '3',
      '--cellularMode',
      'active',
      '--cellularBars',
      '4',
      '--batteryState',
      'charged',
      '--batteryLevel',
      '100',
    ]);
    return;
  }
  await _step(run, 'adb', [
    '-s',
    udid,
    'shell',
    'settings',
    'put',
    'global',
    'sysui_demo_allowed',
    '1',
  ]);
  for (final command in [
    ['enter'],
    ['clock', '-e', 'hhmm', '0941'],
    ['battery', '-e', 'level', '100', '-e', 'plugged', 'false'],
    ['network', '-e', 'wifi', 'show', '-e', 'level', '4'],
    [
      'network',
      '-e',
      'mobile',
      'show',
      '-e',
      'datatype',
      'none',
      '-e',
      'level',
      '4',
    ],
    ['notifications', '-e', 'visible', 'false'],
  ]) {
    await _step(run, 'adb', _demo(udid, command));
  }
}

/// Puts the status bar back the way the device had it.
///
/// Never throws: this runs from the command's `finally`, and a cleanup that
/// masks the failure it was cleaning up after is worse than a status bar left
/// frozen on a device that has already gone away.
Future<void> restoreStatusBar({
  required String platform,
  required String udid,
  ProcessRunner run = Process.run,
}) async {
  if (platform == 'ios') {
    await run('xcrun', ['simctl', 'status_bar', udid, 'clear']);
    return;
  }
  await run('adb', _demo(udid, ['exit']));
}

/// One demo-mode broadcast, as Android's SystemUI takes it.
List<String> _demo(String udid, List<String> command) => [
  '-s',
  udid,
  'shell',
  'am',
  'broadcast',
  '-a',
  'com.android.systemui.demo',
  '-e',
  'command',
  ...command,
];

Future<void> _step(
  ProcessRunner run,
  String executable,
  List<String> arguments,
) async {
  final result = await run(executable, arguments);
  if (result.exitCode != 0) {
    throw ToolchainFailure(
      '$executable ${arguments.join(' ')}',
      result.exitCode,
      '${result.stderr}',
    );
  }
}
