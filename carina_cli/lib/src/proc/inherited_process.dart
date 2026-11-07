import 'dart:io';

/// How a child that owns the terminal is started. [startInherited] satisfies
/// it; a suite passes a fake and reads back the argv.
typedef InheritedSpawn =
    Future<int> Function(
      String executable,
      List<String> arguments, {
      String? workingDirectory,
    });

/// Starts [executable] with this process's stdin, stdout and stderr, and
/// completes with its exit code.
///
/// [ProcessStartMode.inheritStdio] is what keeps the child on a real
/// terminal, which is the whole reason `carina run` can leave `flutter run`'s
/// single-key commands working. Nothing here reads the child's output: the
/// transcript is `script(1)`'s job, not carina's — which is also why this is
/// not a mode on `ProcessStarter`, whose every caller owns the bytes it
/// streams.
///
/// The code is returned raw. A child killed by a signal reports a negative
/// value whose magnitude is the signal number — `dart-sdk/lib/io/process.dart`
/// documents the `[-255..-1]` range — and mapping that to the shell
/// convention is the caller's.
Future<int> startInherited(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
}) async {
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: workingDirectory,
    mode: ProcessStartMode.inheritStdio,
  );
  return process.exitCode;
}
