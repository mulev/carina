import 'dart:io';

import 'package:path/path.dart' as p;

import '../doctor/target_app.dart';
import '../new/flutter_toolchain.dart';
import '../schema/carina_yaml.dart';
import 'shot_delivery.dart';
import 'shot_device_scan.dart';
import 'shot_drive.dart';
import 'shot_fixture_staging.dart';
import 'shot_status_bar.dart';

/// Captures one profile, end to end, and reports whether it delivered
/// everything the contract expected.
///
/// In sequence: clear what an earlier run left, reset the app, stage the
/// fixtures, freeze the status bar, drive the capture and copy the PNGs out.
/// The status-bar restore runs from a `finally`, so a failed drive never
/// leaves a device frozen.
///
/// [flavor] is the product flavor every build here names, or null for an app
/// that declares none.
Future<bool> captureShotProfile(
  ResolvedProfile profile, {
  required TargetApp app,
  required CarinaYaml config,
  required String contract,
  required String? fixtures,
  required String? flavor,
  required String locales,
  required String shots,
  required List<String> expected,
  required String out,
  required ProcessRunner run,
}) async {
  final applicationId = profile.platform == 'ios'
      ? config.app.bundleId
      : config.app.applicationId;
  final buildRoot = p.join(app.root, 'build', 'carina_shots');
  // Absolute, because two processes read this path from two directories:
  // the driver resolves `FLUTTER_TEST_OUTPUTS_DIR` against the app root it
  // runs in, and this process against wherever the user invoked carina. A
  // relative `--root` otherwise has the report written one level deeper
  // than it is looked for, and a finished capture reads as one that left
  // nothing behind.
  final outputs = p.absolute(
    p.join(app.root, 'build', 'carina_shots_${profile.key}'),
  );
  // Everything left from an earlier run, so every file read below is this
  // run's: a stale PNG would otherwise pass the gate for a shot that failed.
  for (final locale
      in Directory(buildRoot).existsSync()
          ? Directory(buildRoot).listSync().whereType<Directory>()
          : <Directory>[]) {
    final stale = Directory(p.join(locale.path, profile.key));
    if (stale.existsSync()) stale.deleteSync(recursive: true);
  }
  if (Directory(outputs).existsSync()) {
    Directory(outputs).deleteSync(recursive: true);
  }
  Directory(outputs).createSync(recursive: true);

  await _reset(profile, applicationId, run);
  try {
    await stageShotFixtures(
      platform: profile.platform,
      deviceId: profile.deviceId,
      applicationId: applicationId,
      projectRoot: app.root,
      flavor: flavor,
      dartDefines: shotDartDefines(
        profile: profile.key,
        locales: locales,
        shots: shots,
      ),
      contractPath: contract,
      fixturesDir: fixtures,
      run: run,
    );
    await freezeStatusBar(
      platform: profile.platform,
      udid: profile.deviceId,
      run: run,
    );
  } on ToolchainFailure catch (error) {
    print('  ✗ ${profile.key}: $error');
    return false;
  }

  try {
    final report = await driveShotCapture(
      projectRoot: app.root,
      profile: profile.key,
      platform: profile.platform,
      deviceId: profile.deviceId,
      flavor: flavor,
      locales: locales,
      shots: shots,
      outputsDir: outputs,
      run: run,
    );
    final delivery = deliverShots(
      buildRoot: buildRoot,
      profile: profile.key,
      outRoot: out,
      version: config.app.version,
      locales: report.locales,
      expected: expected,
    );
    for (final gap in delivery.missing) {
      print('MISSING $gap');
    }
    print(
      '${profile.key}: copied ${delivery.copied} PNG(s) to '
      '$out/${config.app.version}',
    );
    return delivery.missing.isEmpty;
  } on ToolchainFailure catch (error) {
    print('  ✗ ${profile.key}: $error');
    return false;
  } finally {
    await restoreStatusBar(
      platform: profile.platform,
      udid: profile.deviceId,
      run: run,
    );
  }
}

/// Puts the app back to a first install, so the staged fixtures are the only
/// data on screen. A device that never had it is not an error.
Future<void> _reset(
  ResolvedProfile profile,
  String applicationId,
  ProcessRunner run,
) async => profile.platform == 'ios'
    ? await run('xcrun', [
        'simctl',
        'uninstall',
        profile.deviceId,
        applicationId,
      ])
    : await run('adb', [
        '-s',
        profile.deviceId,
        'shell',
        'pm',
        'clear',
        applicationId,
      ]);
