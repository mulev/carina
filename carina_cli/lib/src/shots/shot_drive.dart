import 'dart:convert';
import 'dart:io';

import '../new/flutter_toolchain.dart';

/// What one capture says it did.
typedef ShotDriveReport = ({
  String device,
  List<String> locales,
  List<String> shots,
});

/// What the app is compiled with for a capture.
///
/// The staged binary and the driven binary have to be the same one: the
/// drive uninstalls an app whose APK no longer matches what is on the
/// device, and an uninstall takes the staged fixtures with it. So the build
/// that precedes the install is given these too, not just the drive.
List<String> shotDartDefines({
  required String profile,
  required String locales,
  required String shots,
}) => [
  '--dart-define=CARINA_SHOT_DEVICE=$profile',
  '--dart-define=CARINA_SHOT_LOCALES=$locales',
  '--dart-define=CARINA_SHOT_SHOTS=$shots',
];

/// Runs one `flutter drive` capture and reads back what it reported.
///
/// The defines reach the app; the environment reaches the driver process the
/// drive starts, which is the half that photographs the device.
/// `FLUTTER_TEST_OUTPUTS_DIR` is per profile, so two drives never write one
/// report.
///
/// [flavor] is named whenever the app declares product flavors: a flavored
/// app has no flavorless variant for the drive to resolve.
///
/// Throws [ToolchainFailure] when the drive fails, when it left no report, or
/// when the report names another profile — any of which means the PNGs on
/// disk are not what this run asked for.
Future<ShotDriveReport> driveShotCapture({
  required String projectRoot,
  required String profile,
  required String platform,
  required String deviceId,
  required String? flavor,
  required String locales,
  required String shots,
  required String outputsDir,
  ProcessRunner run = Process.run,
}) async {
  final result = await run(
    'flutter',
    [
      'drive',
      '--no-pub',
      '--driver=test_driver/store_assets_driver.dart',
      '--target=integration_test/store_assets_test.dart',
      ...shotDartDefines(profile: profile, locales: locales, shots: shots),
      if (flavor != null) '--flavor',
      ?flavor,
      '-d',
      deviceId,
    ],
    workingDirectory: projectRoot,
    environment: {
      'CARINA_SHOT_DEVICE': profile,
      'CARINA_SHOT_PLATFORM': platform,
      'CARINA_SHOT_UDID': deviceId,
      'FLUTTER_TEST_OUTPUTS_DIR': outputsDir,
    },
  );
  if (result.exitCode != 0) {
    // Both streams: `flutter drive` prints the app's own failure — the one
    // that says which scene, guard or plugin ended the run — on stdout, and
    // a report naming only stderr sends the reader back to the device.
    throw ToolchainFailure(
      'flutter drive -d $deviceId',
      result.exitCode,
      '${result.stdout}\n${result.stderr}',
    );
  }

  final file = File('$outputsDir/integration_response_data.json');
  if (!file.existsSync()) {
    throw ToolchainFailure(
      'flutter drive -d $deviceId',
      1,
      'the capture left no report at ${file.path}, so nothing says what it '
          'photographed',
    );
  }
  final reported =
      (jsonDecode(file.readAsStringSync())
          as Map<String, dynamic>)['carina_shots'];
  if (reported is! Map<String, dynamic>) {
    throw ToolchainFailure(
      'flutter drive -d $deviceId',
      1,
      'the report at ${file.path} carries no carina_shots block',
    );
  }
  final report = (
    device: reported['device']! as String,
    locales: (reported['locales']! as List<dynamic>).cast<String>(),
    shots: (reported['shots']! as List<dynamic>).cast<String>(),
  );
  if (report.device != profile) {
    throw ToolchainFailure(
      'flutter drive -d $deviceId',
      1,
      'the capture reported profile ${report.device}, not $profile',
    );
  }
  if (report.locales.isEmpty) {
    throw ToolchainFailure(
      'flutter drive -d $deviceId',
      1,
      'the capture reported no locale, so it photographed nothing',
    );
  }
  return report;
}
