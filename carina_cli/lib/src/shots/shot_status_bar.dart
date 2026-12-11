import 'dart:async';
import 'dart:io';

import '../new/flutter_toolchain.dart';
import 'shot_device_scan.dart';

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

/// Puts the status bar back the way the device had it, reporting whether it
/// worked.
///
/// Never throws: this runs from the command's `finally`, and a cleanup that
/// masks the failure it was cleaning up after is worse than a status bar left
/// frozen on a device that has already gone away.
///
/// It does not stay quiet either, which is the half this used to get wrong.
/// A discarded exit code meant a device left at 9:41 with a fake battery
/// outlived the run and nothing said so — found only by a human probing a
/// simulator after a green capture (`carina-3f1`). The caller prints what
/// `false` means; the decision to carry on belongs to the caller too.
Future<bool> restoreStatusBar({
  required String platform,
  required String udid,
  ProcessRunner run = Process.run,
}) async {
  if (platform == 'ios') {
    final cleared = await run('xcrun', ['simctl', 'status_bar', udid, 'clear']);
    return cleared.exitCode == 0;
  }
  final left = await run('adb', _demo(udid, ['exit']));
  // `demo exit` leaves demo mode but leaves the device permitting it, and the
  // flag outlives the run — measured as `sysui_demo_allowed` still 1 on a
  // physical device long afterwards. The shell never undid it either.
  final forbidden = await run('adb', [
    '-s',
    udid,
    'shell',
    'settings',
    'put',
    'global',
    'sysui_demo_allowed',
    '0',
  ]);
  return left.exitCode == 0 && forbidden.exitCode == 0;
}

/// Restores every device in [frozen], emptying it, and says whether all took.
///
/// The port of `trap restore_status_bars EXIT`
/// (`fablum/scripts/capture_web_screenshots.sh:145,160`), which is the half
/// phase 10 left out. The shell appended each frozen device to a file and
/// restored the lot on *any* exit; carina had a `finally` inside one function
/// and a signal handler, so a device frozen by a path either of them missed
/// stayed at 9:41 with nothing left to clear it.
///
/// Every device is attempted even when an earlier one fails: one unreachable
/// simulator must not strand the phone beside it.
Future<bool> restoreFrozenStatusBars(
  List<ResolvedProfile> frozen, {
  ProcessRunner run = Process.run,
}) async {
  var allRestored = true;
  for (final profile in frozen.toList()) {
    final restored = await restoreStatusBar(
      platform: profile.platform,
      udid: profile.deviceId,
      run: run,
    );
    allRestored = allRestored && restored;
    frozen.remove(profile);
  }
  return allRestored;
}

/// Restores every status bar still frozen when this process is interrupted.
///
/// A capture adds its profile to [frozen] before the first override and
/// removes it after the restore, so this list is exactly what is still
/// overridden. Ctrl-C reaches `flutter` directly — it shares carina's process
/// group — and kills the capture wherever it was, which on a device is a
/// frozen clock and a fake battery that outlive the run. Fablum reads a file
/// on the way out for the same reason, because a `( … ) &` branch shares no
/// variables with its parent
/// (`fablum/scripts/capture_web_screenshots.sh:124-128,148-160`).
///
/// Exits 130, the POSIX code for a process killed by SIGINT and this epic's
/// contract for an interrupt. [signals] and [quit] are injectable so a suite
/// proves the path without signalling the test runner.
///
/// The returned subscriptions must be cancelled when the run finishes: a live
/// `ProcessSignal.watch()` keeps the event loop alive, and `carina shots`
/// would never return.
List<StreamSubscription<ProcessSignal>> restoreStatusBarsOnSignal(
  List<ResolvedProfile> frozen, {
  ProcessRunner run = Process.run,
  void Function(int code) quit = exit,
  List<Stream<ProcessSignal>>? signals,
}) {
  Future<void> onSignal(ProcessSignal signal) async {
    for (final profile in frozen.toList()) {
      await restoreStatusBar(
        platform: profile.platform,
        udid: profile.deviceId,
        run: run,
      );
    }
    quit(130);
  }

  // Windows can watch SIGINT and SIGHUP only; sigterm.watch() throws there,
  // and it would throw at registration, before the run starts.
  final watched =
      signals ??
      [
        ProcessSignal.sigint.watch(),
        if (!Platform.isWindows) ProcessSignal.sigterm.watch(),
      ];
  return [for (final stream in watched) stream.listen(onSignal)];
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
