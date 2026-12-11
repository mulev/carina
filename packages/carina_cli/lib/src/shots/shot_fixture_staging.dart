import 'dart:io';

import '../new/flutter_toolchain.dart';

/// The directory an app reads its contract and fixtures from, inside the
/// installed app's documents directory, when it declares none of its own.
/// Mirrors `shotFixtureRoot()` in `carina_shots`; the two packages share the
/// layout, not a library.
const String defaultShotFixtureDirName = 'carina_shot_fixtures';

/// Puts the contract and the app's fixture tree where the harness finds them.
///
/// Nothing here is bundled: demo data has no business in a release build, so
/// it is pushed into the installed app's documents directory instead.
/// [fixturesDir] is null for an app that stages no data of its own — the
/// contract still has to arrive, or the harness has nothing to walk.
///
/// The app is built and then installed: `flutter install` resolves a binary,
/// it never produces one, so on a tree whose variant is not already built it
/// exits with "does not exist. Install failed". The install itself is what
/// creates the app's data directory, which the staging below writes into.
///
/// [dartDefines] are the drive's own, which is what makes the staging
/// survive it: `flutter drive` uninstalls an app whose binary no longer
/// matches the one on the device, and an uninstall takes the staged
/// fixtures with it. Built with the same defines, the drive finds the APK
/// unchanged and reinstalls nothing.
///
/// [flavor] is named for a flavored app, which has no flavorless variant for
/// either command to resolve.
///
/// [fixtureDirName] is the directory the app reads back on the device —
/// `shots.fixture_dir` in its `carina.yaml`, which an app that keeps its own
/// fixture-root helper names here so both sides say the same word.
Future<void> stageShotFixtures({
  required String platform,
  required String deviceId,
  required String applicationId,
  required String projectRoot,
  required String? flavor,
  required List<String> dartDefines,
  required String contractPath,
  required String? fixturesDir,
  String fixtureDirName = defaultShotFixtureDirName,
  ProcessRunner run = Process.run,
}) async {
  if (platform != 'ios' && platform != 'android') {
    throw ArgumentError.value(
      platform,
      'platform',
      'carina stages fixtures on ios and android',
    );
  }
  await _step(run, 'flutter', [
    'build',
    // The simulator is the only iOS target a capture runs on: a physical
    // device's status bar cannot be overridden.
    if (platform == 'ios') ...['ios', '--simulator'] else 'apk',
    '--debug',
    if (flavor != null) '--flavor',
    ?flavor,
    ...dartDefines,
  ], workingDirectory: projectRoot);
  await _step(run, 'flutter', [
    // --debug: install builds release by default, and run-as below needs a
    // debug build to reach the app's private home at all.
    'install',
    '--debug',
    if (flavor != null) '--flavor',
    ?flavor,
    '-d',
    deviceId,
  ], workingDirectory: projectRoot);

  if (platform == 'ios') {
    final container = await _step(run, 'xcrun', [
      'simctl',
      'get_app_container',
      deviceId,
      applicationId,
      'data',
    ]);
    final staged = '${container.trim()}/Documents/$fixtureDirName';
    await _step(run, 'rm', ['-rf', staged]);
    await _step(run, 'mkdir', ['-p', staged]);
    if (fixturesDir != null) {
      await _step(run, 'cp', ['-R', '$fixturesDir/.', '$staged/']);
    }
    await _step(run, 'cp', [contractPath, '$staged/shots.json']);
    return;
  }

  final pushed = '/data/local/tmp/$fixtureDirName';
  await _step(run, 'adb', ['-s', deviceId, 'shell', 'rm', '-rf', pushed]);
  if (fixturesDir != null) {
    await _step(run, 'adb', ['-s', deviceId, 'push', fixturesDir, pushed]);
  }
  await _step(run, 'adb', [
    '-s',
    deviceId,
    'push',
    contractPath,
    '$pushed/shots.json',
  ]);
  // run-as reaches the debug app's private home; app_flutter is what
  // path_provider returns for the documents directory on Android.
  await _step(run, 'adb', [
    '-s',
    deviceId,
    'shell',
    "run-as $applicationId sh -c 'rm -rf app_flutter/$fixtureDirName; "
        'mkdir -p app_flutter; cp -r $pushed app_flutter/\'',
  ]);
}

/// Runs one step and returns its stdout, failing loudly on anything else.
Future<String> _step(
  ProcessRunner run,
  String executable,
  List<String> arguments, {
  String? workingDirectory,
}) async {
  final result = await run(
    executable,
    arguments,
    workingDirectory: workingDirectory,
  );
  if (result.exitCode != 0) {
    throw ToolchainFailure(
      '$executable ${arguments.join(' ')}',
      result.exitCode,
      '${result.stderr}',
    );
  }
  return '${result.stdout}';
}
