import 'dart:io';

/// One command a module asked for, with everything it was asked with.
typedef RecordedRun = ({
  String executable,
  List<String> arguments,
  String? workingDirectory,
  Map<String, String>? environment,
});

/// A [ProcessRunner] that spawns nothing and remembers everything.
///
/// [respond] decides each call's result, and is where a case writes the file
/// the real tool would have written.
class RecordingProcessRunner {
  /// Answers every call with [respond], or with a clean exit when it is null.
  RecordingProcessRunner([this.respond]);

  /// What the tool "did", per call.
  final ProcessResult Function(RecordedRun call)? respond;

  /// Every call, in order.
  final List<RecordedRun> calls = [];

  /// Each call as a user would have typed it.
  List<String> get argv => [
    for (final call in calls) '${call.executable} ${call.arguments.join(' ')}',
  ];

  /// The runner itself, passed as `run:` to a module.
  Future<ProcessResult> call(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
  }) async {
    final call = (
      executable: executable,
      arguments: arguments,
      workingDirectory: workingDirectory,
      environment: environment,
    );
    calls.add(call);
    return respond?.call(call) ?? ProcessResult(1, 0, '', '');
  }
}
