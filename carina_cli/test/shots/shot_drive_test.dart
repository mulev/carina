import 'dart:io';

import 'package:carina_cli/src/new/flutter_toolchain.dart';
import 'package:carina_cli/src/shots/shot_drive.dart';
import 'package:test/test.dart';

import '../helpers/recording_process.dart';

void main() {
  late Directory outputs;

  setUp(() {
    outputs = Directory.systemTemp.createTempSync('carina_shots_outputs_');
  });

  tearDown(() {
    if (outputs.existsSync()) outputs.deleteSync(recursive: true);
  });

  void writeReport(String body) => File(
    '${outputs.path}/integration_response_data.json',
  ).writeAsStringSync(body);

  Future<ShotDriveReport> drive(
    RecordingProcessRunner runner, {
    String? flavor,
  }) => driveShotCapture(
    projectRoot: '/app',
    profile: 'iphone',
    platform: 'ios',
    deviceId: 'UDID-1',
    flavor: flavor,
    locales: 'en,de',
    shots: '',
    outputsDir: outputs.path,
    run: runner.call,
  );

  test(
    'the argv names the driver, the target, the defines and the device',
    () async {
      writeReport(
        '{"carina_shots": {"device": "iphone", "locales": ["en"], '
        '"shots": ["en/iphone/S01"]}}',
      );
      final runner = RecordingProcessRunner();

      await drive(runner);

      expect(
        runner.argv.single,
        [
          'flutter drive --no-pub',
          '--driver=test_driver/store_assets_driver.dart',
          '--target=integration_test/store_assets_test.dart',
          '--dart-define=CARINA_SHOT_DEVICE=iphone',
          '--dart-define=CARINA_SHOT_LOCALES=en,de',
          '--dart-define=CARINA_SHOT_SHOTS=',
          '-d UDID-1',
        ].join(' '),
      );
      expect(runner.calls.single.workingDirectory, '/app');
    },
  );

  test('a flavored app is driven with its flavor', () async {
    writeReport(
      '{"carina_shots": {"device": "iphone", "locales": ["en"], '
      '"shots": ["en/iphone/S01"]}}',
    );
    final runner = RecordingProcessRunner();

    await drive(runner, flavor: 'prod');

    expect(
      runner.argv.single,
      [
        'flutter drive --no-pub',
        '--driver=test_driver/store_assets_driver.dart',
        '--target=integration_test/store_assets_test.dart',
        '--dart-define=CARINA_SHOT_DEVICE=iphone',
        '--dart-define=CARINA_SHOT_LOCALES=en,de',
        '--dart-define=CARINA_SHOT_SHOTS=',
        '--flavor prod',
        '-d UDID-1',
      ].join(' '),
    );
  });

  test('the driver process is told which device it is photographing', () async {
    writeReport(
      '{"carina_shots": {"device": "iphone", "locales": ["en"], '
      '"shots": []}}',
    );
    final runner = RecordingProcessRunner();

    await drive(runner);

    expect(runner.calls.single.environment, {
      'CARINA_SHOT_DEVICE': 'iphone',
      'CARINA_SHOT_PLATFORM': 'ios',
      'CARINA_SHOT_UDID': 'UDID-1',
      'FLUTTER_TEST_OUTPUTS_DIR': outputs.path,
    });
  });

  test('the report is read back out of the outputs directory', () async {
    writeReport(
      '{"carina_shots": {"device": "iphone", "locales": ["en", "de"], '
      '"shots": ["en/iphone/S01", "de/iphone/S01"]}}',
    );

    final report = await drive(RecordingProcessRunner());

    expect(report.locales, ['en', 'de']);
    expect(report.shots, ['en/iphone/S01', 'de/iphone/S01']);
  });

  test('a missing report file is a failed drive', () async {
    await expectLater(
      drive(RecordingProcessRunner()),
      throwsA(isA<ToolchainFailure>()),
    );
  });

  test('a report naming another profile is a failed drive', () async {
    writeReport(
      '{"carina_shots": {"device": "ipad", "locales": ["en"], "shots": []}}',
    );

    await expectLater(
      drive(RecordingProcessRunner()),
      throwsA(isA<ToolchainFailure>()),
    );
  });

  test('a report that lists no locale is a failed drive', () async {
    writeReport(
      '{"carina_shots": {"device": "iphone", "locales": [], "shots": []}}',
    );

    await expectLater(
      drive(RecordingProcessRunner()),
      throwsA(isA<ToolchainFailure>()),
    );
  });

  test('a non-zero drive fails even when it left a report behind', () async {
    writeReport(
      '{"carina_shots": {"device": "iphone", "locales": ["en"], '
      '"shots": []}}',
    );
    final runner = RecordingProcessRunner(
      (call) => ProcessResult(1, 1, '', 'the app crashed'),
    );

    await expectLater(drive(runner), throwsA(isA<ToolchainFailure>()));
  });
}
