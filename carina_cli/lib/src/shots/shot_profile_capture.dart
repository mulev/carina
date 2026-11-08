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

/// The test `carina shots --seed-test` runs, relative to the app root.
///
/// Hardcoded, like the capture target `shot_drive.dart` names: the app owns
/// the file, carina owns the path, and the two are siblings
/// (`fablum/scripts/capture_web_screenshots.sh:313`).
const String shotSeedEntrypoint =
    'integration_test/store_assets_seed_test.dart';

/// Puts [profile]'s device back to a first install with this run's fixtures
/// on it.
///
/// Shared by [captureShotProfile] and [runShotSeedTest]: both need the same
/// device state, and the shell runs both from the same place
/// (`fablum/scripts/capture_web_screenshots.sh:302-317`).
///
/// Throws [ToolchainFailure] when a build, an install or a push failed.
Future<void> prepareShotDevice(
  ResolvedProfile profile, {
  required TargetApp app,
  required CarinaYaml config,
  required String contract,
  required String? fixtures,
  required String? flavor,
  required List<String> dartDefines,
  required ProcessRunner run,
}) async {
  final applicationId = profile.platform == 'ios'
      ? config.app.bundleId
      : config.app.applicationId;
  // Puts the app back to a first install, so the staged fixtures are the only
  // data on screen. A device that never had it is not an error.
  await (profile.platform == 'ios'
      ? run('xcrun', ['simctl', 'uninstall', profile.deviceId, applicationId])
      : run('adb', [
          '-s',
          profile.deviceId,
          'shell',
          'pm',
          'clear',
          applicationId,
        ]));
  await stageShotFixtures(
    platform: profile.platform,
    deviceId: profile.deviceId,
    applicationId: applicationId,
    projectRoot: app.root,
    flavor: flavor,
    dartDefines: dartDefines,
    contractPath: contract,
    fixturesDir: fixtures,
    run: run,
  );
}

/// Captures one profile, end to end, and reports whether it delivered
/// everything the contract expected.
///
/// In sequence: clear what an earlier run left, reset the app, stage the
/// fixtures, freeze the status bar, drive the capture and copy the PNGs out.
/// The status-bar restore runs from a `finally`, so a failed drive never
/// leaves a device frozen, and [frozen] carries this profile for as long as
/// its override is live so an interrupt can clear it
/// (`shot_status_bar.dart`'s `restoreStatusBarsOnSignal`).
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
  required List<ResolvedProfile> frozen,
}) async {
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

  try {
    await prepareShotDevice(
      profile,
      app: app,
      config: config,
      contract: contract,
      fixtures: fixtures,
      flavor: flavor,
      dartDefines: shotDartDefines(
        profile: profile.key,
        locales: locales,
        shots: shots,
      ),
      run: run,
    );
  } on ToolchainFailure catch (error) {
    print('  ✗ ${profile.key}: $error');
    return false;
  }

  try {
    // Registered before the first override, not after it: a freeze that fails
    // halfway through Android's six demo-mode broadcasts has already changed
    // the device. Fablum records the device once the whole sequence returned
    // (`capture_web_screenshots.sh:145`) and has that hole.
    frozen.add(profile);
    await freezeStatusBar(
      platform: profile.platform,
      udid: profile.deviceId,
      run: run,
    );

    ShotDriveReport? report;
    ToolchainFailure? failed;
    try {
      report = await driveShotCapture(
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
    } on ToolchainFailure catch (error) {
      failed = error;
    }

    // Delivered even after a failed drive: everything under the build root
    // was deleted above, so every PNG in it is this run's, and the delivered
    // tree is the only artifact a store listing import ever reads. The run
    // still fails below (capture_web_screenshots.sh:337-357).
    final version = shotVersionDirectory(config.app.version);
    final delivery = deliverShots(
      buildRoot: buildRoot,
      profile: profile.key,
      outRoot: out,
      version: config.app.version,
      locales: report?.locales ?? const [],
      expected: expected,
    );
    print('${profile.key}: copied ${delivery.copied} PNG(s) to $out/$version');
    if (failed != null) {
      print('  ✗ ${profile.key}: $failed');
      return false;
    }

    for (final locale in delivery.locales) {
      for (final shot in locale.missing) {
        print('MISSING ${locale.locale} ${profile.key} $shot');
      }
      print(
        '${locale.locale} ${profile.key}: '
        '${locale.found}/${locale.total} shots',
      );
    }
    return delivery.locales.every((locale) => locale.missing.isEmpty);
  } on ToolchainFailure catch (error) {
    print('  ✗ ${profile.key}: $error');
    return false;
  } finally {
    final restored = await restoreStatusBar(
      platform: profile.platform,
      udid: profile.deviceId,
      run: run,
    );
    if (!restored) {
      // Not a thrown failure: this is the `finally` of a run that may already
      // be reporting something worse. But it is said out loud, because the
      // device is left at 9:41 with a fake battery and the next person to use
      // it has no way to know why.
      print(
        '  ! ${profile.key}: status bar not restored on ${profile.deviceId}. '
        'Clear it with: '
        '${profile.platform == 'ios' ? 'xcrun simctl status_bar ${profile.deviceId} clear' : 'adb -s ${profile.deviceId} shell am broadcast -a com.android.systemui.demo -e command exit'}',
      );
    }
    frozen.remove(profile);
  }
}

/// Stages the fixtures, then runs the app's seed test on [profile]'s device.
///
/// Photographs nothing and writes no PNG. This is the mode for writing a
/// fixture rather than shipping one: the seed test asserts that what was
/// staged is what the scenes expect, which is the check a capture cannot make
/// for you (`capture_web_screenshots.sh:312-317`).
Future<bool> runShotSeedTest(
  ResolvedProfile profile, {
  required TargetApp app,
  required CarinaYaml config,
  required String contract,
  required String? fixtures,
  required String? flavor,
  required String locales,
  required String shots,
  required ProcessRunner run,
}) async {
  try {
    await prepareShotDevice(
      profile,
      app: app,
      config: config,
      contract: contract,
      fixtures: fixtures,
      flavor: flavor,
      dartDefines: shotDartDefines(
        profile: profile.key,
        locales: locales,
        shots: shots,
      ),
      run: run,
    );
  } on ToolchainFailure catch (error) {
    print('  ✗ ${profile.key}: $error');
    return false;
  }

  final result = await run('flutter', [
    'test',
    '--no-pub',
    shotSeedEntrypoint,
    if (flavor != null) '--flavor',
    ?flavor,
    '-d',
    profile.deviceId,
  ], workingDirectory: app.root);
  if (result.exitCode == 0) return true;
  print('  ✗ ${profile.key}: the seed test exited ${result.exitCode}');
  return false;
}
