import 'dart:io';

import '../proc/process_host.dart';

/// Wipes the app's on-device state before a run so each run starts from a
/// clean container, independent of boot state.
///
/// Without this, `flutter test` reinstalls the app but does not clear its
/// data, so a second run on the same warm device inherits the previous run's
/// persisted SQLite state and its `code_cache` fixture debris. The resumed
/// background work then contends with the early test files for the shared DB,
/// the network and the rate limiter — inflating run time several-fold until
/// the backlog drains (`fablum/scripts/run_integration_tests.sh:301-315`).
///
/// [appId] is the Android `application_id` or the iOS `bundle_id`: carina has
/// two ids where fablum has one (`run_integration_tests.sh:316`), and they
/// differ in practice — `carina/example/carina.yaml:10-11` reads
/// `bundle_id: dev.madbunnies.carinaexample` against
/// `application_id: dev.madbunnies.carina_example`. Passing one for both
/// clears nothing on one of the two platforms, and the suite silently keeps
/// inheriting state.
///
/// Failures are ignored on purpose: the first run on a device has nothing to
/// clear, and that is not an error. So is a missing tool — [capture] reports
/// one as a result rather than an exception.
Future<void> resetAppState({
  required String platform,
  required String deviceId,
  required String appId,
  required bool isVirtual,
  required ProcessStarter starter,
  required IOSink log,
}) async {
  switch (platform) {
    case 'android':
      await _clearAndroidData(starter, deviceId, appId);
    case 'ios':
      // `simctl uninstall` addresses a simulator. With a physical iPhone as
      // the iOS target there is nothing for it to address, so the arm is
      // skipped and says so: a physical iOS run inherits the previous run's
      // app state. Closing that needs `xcrun devicectl device uninstall app`,
      // which no script in any of the three repos uses, and this is a port of
      // measured behaviour.
      if (!isVirtual) {
        log.writeln(
          '  App state not reset: $deviceId is a physical device and simctl '
          'cannot address it.',
        );
        return;
      }
      await capture(starter, 'xcrun', ['simctl', 'uninstall', deviceId, appId]);
  }
}

/// Reclaims device space after a run so leaked artifacts do not accumulate
/// across sessions.
///
/// The fixture loader copies each fixture into a fresh `code_cache` temp dir
/// and never deletes it; over many runs this fills an Android emulator's
/// `/data` partition and breaks the next install with
/// INSTALL_FAILED_INSUFFICIENT_STORAGE. `pm clear` drops the data dir
/// (`code_cache` included) while leaving the app installed. Android only — the
/// iOS simulator does not exhibit the exhaustion
/// (`fablum/scripts/run_integration_tests.sh:335-341`).
Future<void> cleanupAppState({
  required String platform,
  required String deviceId,
  required String appId,
  required ProcessStarter starter,
}) async {
  if (platform != 'android') return;
  await _clearAndroidData(starter, deviceId, appId);
}

/// `pm clear` — drops the app's data dir while leaving it installed.
Future<void> _clearAndroidData(
  ProcessStarter starter,
  String deviceId,
  String appId,
) => capture(starter, 'adb', ['-s', deviceId, 'shell', 'pm', 'clear', appId]);
