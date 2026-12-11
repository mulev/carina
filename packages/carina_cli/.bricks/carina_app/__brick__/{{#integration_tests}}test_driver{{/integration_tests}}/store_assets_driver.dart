import 'dart:async';
import 'dart:io';

// The host half only. This program is compiled for the plain Dart VM, which
// the umbrella library cannot be: it re-exports the capture harness, and
// `flutter_test` there crashes the front end.
import 'package:carina_shots/host.dart';
import 'package:flutter_driver/flutter_driver.dart';
import 'package:integration_test/integration_test_driver_extended.dart';

/// The host half of a store-asset capture.
///
/// It photographs the device whenever the app reports a screen is ready.
/// `carina shots` starts it and sets the three variables below; running it by
/// hand is not supported.
Future<void> main() async {
  final device = Platform.environment['CARINA_SHOT_DEVICE'] ?? '';
  final platform = Platform.environment['CARINA_SHOT_PLATFORM'] ?? '';
  final udid = Platform.environment['CARINA_SHOT_UDID'] ?? '';
  if (device.isEmpty || platform.isEmpty || udid.isEmpty) {
    stderr.writeln(
      'store_assets_driver: run this through `carina shots`, which sets '
      'CARINA_SHOT_DEVICE, CARINA_SHOT_PLATFORM and CARINA_SHOT_UDID.',
    );
    exit(2);
  }

  final driver = await FlutterDriver.connect();
  // Runs alongside integrationDriver, which blocks until the last test ends.
  unawaited(
    serveShotCaptures(
      callExtension: (method, args) async =>
          (await driver.serviceClient.callServiceExtension(
            method,
            isolateId: driver.appIsolate.id,
            args: args,
          )).json!,
      device: device,
      platform: platform,
      udid: udid,
    ),
  );
  await integrationDriver(driver: driver); // exits the process
}
