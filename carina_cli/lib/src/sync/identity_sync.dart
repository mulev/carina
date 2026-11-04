import 'dart:io';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'android_target.dart';
import 'executable_bit.dart';
import 'ios_target.dart';
import 'linux_target.dart';
import 'macos_target.dart';
import 'pubspec_target.dart';
import 'stale_identity_scan.dart';
import 'sync_report.dart';
import 'sync_target.dart';
import 'toolchain_target.dart';
import 'web_target.dart';
import 'windows_target.dart';

/// Raised when `carina.yaml` declares a platform the app has not created.
class MissingPlatformException implements Exception {
  /// Reports that [platform] is declared but [directory] is not there.
  const MissingPlatformException(this.platform, this.directory);

  /// The platform `carina.yaml` lists.
  final String platform;

  /// The directory that would hold it.
  final String directory;

  @override
  String toString() =>
      'carina.yaml declares the $platform platform, which this app has not '
      'created: $directory';
}

/// Runs every declared platform writer against one identity.
///
/// This is where idempotency is enforced, once, for all seven writers: a
/// writer returns the bytes it would put in a file, and only a file whose
/// bytes actually differ is opened for writing. A second run therefore writes
/// nothing and leaves every modification time alone.
class IdentitySync {
  /// Syncs [app] to [config].
  ///
  /// The targets are injectable so a case can assert ordering and skipping
  /// without a native project on disk.
  IdentitySync(
    this.app,
    this.config, {
    List<SyncTarget>? platformTargets,
    SyncTarget? pubspecTarget,
    this._toolchainTarget = const ToolchainTarget(),
    this._testRigTarget,
    this._scan = const StaleIdentityScan(),
  }) : _platformTargets = platformTargets ?? _defaultTargets,
       _pubspecTarget = pubspecTarget ?? const PubspecTarget();

  /// The app being synced.
  final TargetApp app;

  /// The identity it is synced to.
  final CarinaYaml config;

  final List<SyncTarget> _platformTargets;
  final SyncTarget _pubspecTarget;
  final SyncTarget _toolchainTarget;
  final SyncTarget? _testRigTarget;
  final StaleIdentityScan _scan;

  /// Computes every change, performs the ones that alter a file, and reports.
  ///
  /// Throws [MissingPlatformException] when `platforms:` names a project the
  /// app has not created: the config is lying about the app, and a silent pass
  /// would hide it.
  SyncReport run({bool dryRun = false, bool staleCheck = true}) {
    final skipped = <String>[];
    // pubspec.yaml is not a platform, so it is never gated and never skipped:
    // every Flutter app has one, and an app that declared no platforms at all
    // would still need its name and description synced. The toolchain is
    // ungated for the same reason — an app with no native project still runs
    // on a Flutter SDK. The test rig is too: what it writes is gated by
    // `scripts:`, which the target reads itself.
    final changes = [
      ..._pubspecTarget.apply(app, config),
      ..._toolchainTarget.apply(app, config),
      ...?_testRigTarget?.apply(app, config),
    ];
    for (final target in _platformTargets) {
      if (!config.platforms.contains(target.id)) {
        skipped.add(target.id);
        continue;
      }
      if (!target.isPresent(app)) {
        throw MissingPlatformException(target.id, app.platformDir(target.id));
      }
      changes.addAll(target.apply(app, config));
    }
    if (!dryRun) {
      for (final change in changes.where((change) => change.isWrite)) {
        final file = File(change.path);
        // A declared test-rig facet can be the first thing to put a file in
        // `scripts/`, which `flutter create` never made.
        file.parent.createSync(recursive: true);
        file.writeAsStringSync(change.after);
      }
      makeExecutable([
        for (final change in changes)
          if (change.isWrite && change.executable) change.path,
      ]);
    }
    return SyncReport(
      root: app.root,
      changes: changes,
      skipped: skipped,
      stale: staleCheck ? _scan.run(app, config) : const [],
      dryRun: dryRun,
    );
  }
}

/// The six platform writers, in the order a report lists them.
const _defaultTargets = <SyncTarget>[
  IosTarget(),
  AndroidTarget(),
  MacosTarget(),
  WindowsTarget(),
  LinuxTarget(),
  WebTarget(),
];
