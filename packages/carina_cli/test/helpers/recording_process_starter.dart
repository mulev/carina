import 'dart:convert';
import 'dart:io';

/// One child a module asked to start, with everything it was asked with.
typedef RecordedStart = ({
  String executable,
  List<String> arguments,
  String? workingDirectory,
  Map<String, String>? environment,
});

/// What the fake child writes and how it ends.
///
/// [exitCode] is a future on purpose: a test that hands back an uncompleted
/// one holds the child open for as long as it likes, which is how two live
/// children are proved without sleeping.
typedef ScriptedProcess = ({
  List<String> stdout,
  List<String> stderr,
  Future<int> exitCode,
});

/// A child that prints [stdout] and [stderr], then exits with [exitCode].
///
/// The common case; a child that has to stay alive while a test asserts
/// something takes a [ScriptedProcess] with a `Completer`'s future instead.
ScriptedProcess scriptedProcess({
  List<String> stdout = const [],
  List<String> stderr = const [],
  int exitCode = 0,
}) => (stdout: stdout, stderr: stderr, exitCode: Future.value(exitCode));

/// A `ProcessStarter` that spawns nothing and remembers everything.
///
/// The streaming counterpart of `RecordingProcessRunner`
/// (`test/helpers/recording_process.dart`): it answers with a [Process] whose
/// output arrives as scripted lines, because `proc/` streams a suite's output
/// while it runs rather than reading a `ProcessResult` at the end.
class RecordingProcessStarter {
  /// Answers every call with [respond], or with a silent clean exit when it
  /// is null.
  RecordingProcessStarter([this.respond]);

  /// What the child "does", per call.
  ///
  /// A closure that throws [ProcessException] rather than returning is how a
  /// test spells "this tool is not installed" — the case `capture` has to
  /// turn into a result instead of letting it escape.
  final ScriptedProcess Function(RecordedStart call)? respond;

  /// Every call, in order.
  final List<RecordedStart> calls = [];

  /// Every child this fake handed back, in order.
  ///
  /// A test reads [FakeProcess.killedWith] off one to assert that cleanup
  /// reached it.
  final List<FakeProcess> started = [];

  /// Each call as a user would have typed it.
  List<String> get argv => [
    for (final call in calls) '${call.executable} ${call.arguments.join(' ')}',
  ];

  /// The starter itself, passed as `starter:` to a `SuiteRunner` or as
  /// `start:` to a `ProcessHost`.
  Future<Process> call(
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
    final script =
        respond?.call(call) ??
        (
          stdout: const <String>[],
          stderr: const <String>[],
          exitCode: Future.value(0),
        );
    final process = FakeProcess(pid: 90000 + calls.length, script: script);
    started.add(process);
    return process;
  }
}

/// The child a [RecordingProcessStarter] hands back.
///
/// Its pid is never a real one and [kill] signals nothing: cleanup reaches a
/// direct child through this object, so a unit test can assert the kill order
/// without touching a process on the machine running it.
class FakeProcess implements Process {
  /// Plays [script] back as this child's streams, pid and exit code.
  FakeProcess({required this.pid, required ScriptedProcess script})
    : exitCode = script.exitCode,
      stdout = _bytes(script.stdout),
      stderr = _bytes(script.stderr);

  @override
  final int pid;

  @override
  final Future<int> exitCode;

  @override
  final Stream<List<int>> stdout;

  @override
  final Stream<List<int>> stderr;

  /// Which signal [kill] was called with, or null while it has not been.
  ProcessSignal? killedWith;

  @override
  IOSink get stdin => throw UnsupportedError('a scripted child reads nothing');

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    killedWith = signal;
    return true;
  }

  static Stream<List<int>> _bytes(List<String> lines) =>
      Stream.fromIterable([for (final line in lines) utf8.encode('$line\n')]);
}
