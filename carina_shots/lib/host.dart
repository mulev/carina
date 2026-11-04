/// The half of a capture that runs on the host.
///
/// `flutter drive` compiles the driver program for the plain Dart VM, where
/// none of Flutter's engine exists — so this library reaches no part of the
/// package that imports `flutter_test`, and the driver imports it rather
/// than the umbrella. A host program that takes the umbrella instead does
/// not fail to link: it crashes the front end in the FFI transformer, which
/// names neither the import nor the package.
library;

import 'dart:io';

import 'src/shot_capture_command.dart';
import 'src/shot_protocol.dart';

/// Invokes a VM service extension on the app isolate.
///
/// `FlutterDriver.serviceClient.callServiceExtension` wired through by the
/// caller — passing it in rather than taking it is what keeps
/// `flutter_driver` and `integration_test` out of this package's pubspec.
typedef ShotExtensionCall =
    Future<Map<String, dynamic>> Function(
      String method,
      Map<String, String> args,
    );

/// How a host tool is run. The default keeps the PNG bytes intact.
typedef ShotProcessRunner =
    Future<ProcessResult> Function(String executable, List<String> arguments);

/// Polls the device for a screen that is ready, photographs it, answers.
///
/// Returns when the device reports the run finished. A poll that throws is
/// retried: the extensions are registered by the capture itself, so every
/// poll before the app has booted — and every poll after it is gone — fails,
/// and neither is this loop's verdict to give.
Future<void> serveShotCaptures({
  required ShotExtensionCall callExtension,
  required String device,
  required String platform,
  required String udid,
  String buildRoot = 'build/carina_shots',
  Duration pollInterval = const Duration(milliseconds: 100),
  ShotProcessRunner runProcess = _photograph,
}) async {
  while (true) {
    final Map<String, dynamic> pending;
    try {
      pending = await callExtension(shotPollExtension, const {});
    } on Object {
      await Future<void>.delayed(pollInterval);
      continue;
    }

    switch (pending[shotStateKey] as String?) {
      case shotIdleState:
        await Future<void>.delayed(pollInterval);
      case shotCaptureState:
        String? error;
        try {
          if (pending[shotDeviceKey] != device) {
            throw StateError(
              'the app was built for ${pending[shotDeviceKey]}, but this '
              'driver is serving $device',
            );
          }
          await _capture(
            runProcess: runProcess,
            platform: platform,
            udid: udid,
            buildRoot: buildRoot,
            device: device,
            locale: pending[shotLocaleKey]! as String,
            shot: pending[shotIdKey]! as String,
          );
        } on Object catch (failure) {
          error = '$failure';
        }
        await callExtension(shotDoneExtension, {shotErrorKey: ?error});
      default: // 'finished', or anything unexpected
        return;
    }
  }
}

Future<ProcessResult> _photograph(String executable, List<String> arguments) =>
    // stdoutEncoding: null keeps the PNG bytes intact; stderr stays text.
    Process.run(executable, arguments, stdoutEncoding: null);

Future<void> _capture({
  required ShotProcessRunner runProcess,
  required String platform,
  required String udid,
  required String buildRoot,
  required String device,
  required String locale,
  required String shot,
}) async {
  final file = File(
    shotOutputPath(
      buildRoot: buildRoot,
      locale: locale,
      device: device,
      shot: shot,
    ),
  );
  await file.parent.create(recursive: true);

  final command = captureCommand(
    platform: platform,
    udid: udid,
    // Absolute: simctl resolves a relative path somewhere of its own and
    // fails with "The folder doesn't exist".
    outputPath: file.absolute.path,
  );
  final result = await runProcess(command.executable, command.arguments);
  if (result.exitCode != 0) {
    throw StateError(
      '${command.executable} ${command.arguments.join(' ')} exited '
      '${result.exitCode}: ${result.stderr}',
    );
  }
  if (command.stdoutIsImage) {
    await file.writeAsBytes(result.stdout as List<int>);
  }
  if (!file.existsSync() || await file.length() == 0) {
    throw StateError('${file.path} was not written');
  }
}
