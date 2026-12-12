import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// The longest a one-shot probe may take before it is killed.
///
/// Probes answer a question — which devices are attached, which simulators
/// exist, where the JDK is — and all of them are fast on a healthy machine.
/// Two minutes is far past any of them and short enough that a hung one is
/// noticed rather than waited out. Every suite deadline sits downstream of
/// a probe, so none of them can bound it.
const captureDeadline = Duration(minutes: 2);

/// How a child process is started. `Process.start` satisfies it; a suite
/// passes a fake and reads back the argv.
///
/// Streaming, unlike `ProcessRunner` in `new/flutter_toolchain.dart`: a test
/// suite runs for minutes and its output has to reach the terminal while it
/// runs, so the caller needs the [Process], not a [ProcessResult] it would
/// only see at the end.
typedef ProcessStarter =
    Future<Process> Function(
      String executable,
      List<String> arguments, {
      String? workingDirectory,
      Map<String, String>? environment,
    });

/// Starts child processes and keeps the live ones signallable.
///
/// Three jobs that share one piece of state — the seam that starts a child,
/// the list of children still running, and the handler that has to reach that
/// same list on a Ctrl-C.
class ProcessHost {
  /// `start` is the seam; `killPid` signals a grandchild the host has no
  /// handle for, injected so a suite can assert the kill order without
  /// signalling a pid on the machine running it; [interrupts] is the signal
  /// source, injected so a suite can raise one without installing a handler
  /// in the test runner's own process.
  ProcessHost({
    this._start = Process.start,
    this._killPid = Process.killPid,
    Stream<ProcessSignal>? interrupts,
  }) {
    _signals = (interrupts ?? _realSignals()).listen((_) => _onInterrupt());
  }

  final ProcessStarter _start;
  final bool Function(int pid) _killPid;
  late final StreamSubscription<ProcessSignal> _signals;
  final List<Process> _live = [];
  final Completer<int> _interrupted = Completer<int>();

  /// The children still running, in the order they were started.
  List<Process> get live => List.unmodifiable(_live);

  /// Completes with 130 once an interrupt has been handled.
  ///
  /// A command awaits `Future.any([work, host.interrupted])` and returns
  /// whichever lands first, so an interrupted run reports the POSIX
  /// `128 + SIGINT` rather than fablum's arbitrary 2 — `2` already means
  /// "misconfigured" in carina's CLI and in `./validate`.
  Future<int> get interrupted => _interrupted.future;

  /// Whether an interrupt has been handled, read synchronously.
  ///
  /// [interrupted] says *that* the run ends; this says it in time for a
  /// dispatch loop to stop handing out the next suite. Dart cannot cancel a
  /// body already in flight, so without this the loop kept spawning children
  /// on a host whose signal subscription was already cancelled, and the next
  /// Ctrl-C orphaned them.
  bool get stopped => _interrupted.isCompleted;

  /// Starts a child and tracks it until it exits.
  ///
  /// This method is itself a [ProcessStarter]: pass `host.start` as a
  /// `SuiteRunner`'s `starter` and every suite the runner spawns is tracked.
  Future<Process> start(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    Map<String, String>? environment,
  }) async {
    final process = await _start(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
    );
    _live.add(process);
    // Dropped the moment it is reaped: the branches of a parallel run finish
    // a minute apart, and signalling a pid the host no longer owns hits
    // whatever the OS assigned to it in the meantime.
    unawaited(process.exitCode.then((_) => _live.remove(process)));
    return process;
  }

  /// Signals every live child and everything below it, deepest first.
  Future<void> terminateAll() async {
    for (final child in _live.toList().reversed) {
      await killTree(child, _start, killPid: _killPid);
    }
    _live.clear();
  }

  /// Stops listening for interrupts.
  ///
  /// Every command that builds a host ends with this: a listened
  /// [ProcessSignal] stream keeps the VM alive, so a command that simply
  /// returns never exits.
  Future<void> dispose() => _signals.cancel();

  Future<void> _onInterrupt() async {
    await terminateAll();
    await dispose();
    if (!_interrupted.isCompleted) _interrupted.complete(130);
  }

  /// SIGINT and SIGTERM on one stream.
  ///
  /// Both resolve to the same exit code: the epic names one interrupt code,
  /// and a caller sending `SIGTERM` to a test runner means what the developer
  /// who pressed Ctrl-C means.
  static Stream<ProcessSignal> _realSignals() {
    final signals = StreamController<ProcessSignal>();
    final watches = [
      ProcessSignal.sigint.watch().listen(signals.add),
      ProcessSignal.sigterm.watch().listen(signals.add),
    ];
    signals.onCancel = () async {
      for (final watch in watches) {
        await watch.cancel();
      }
    };
    return signals.stream;
  }
}

/// Signals [child] and everything below it, deepest first.
///
/// Lifted out of [ProcessHost.terminateAll] so a timed-out suite is killed the
/// same way a Ctrl-C kills every live one. Signalling a parent first leaves a
/// grandchild alive long enough to inherit `init` and keep a device, a Gradle
/// daemon or a simulator busy — what fablum's `kill_tree`
/// (`scripts/run_integration_tests.sh:115-121`) was written to stop.
///
/// [killPid] is injected for the reason [ProcessHost] injects it: a suite
/// asserts the kill order without signalling a pid on the machine running it.
Future<void> killTree(
  Process child,
  ProcessStarter starter, {
  bool Function(int pid) killPid = Process.killPid,
}) async {
  for (final descendant in await descendantsDeepestFirst(child.pid, starter)) {
    killPid(descendant);
  }
  child.kill();
}

/// Runs [body] with a host that owns every child it starts, then disposes it.
///
/// The four `carina test` commands share this rather than four copies. A
/// command that builds no host spawns through `Process.start`, where a Ctrl-C
/// reaches carina and orphans the suite's children (`carina-c0k`); a command
/// that builds one and forgets [ProcessHost.dispose] never exits, because a
/// listened `ProcessSignal` stream keeps the VM alive.
///
/// [starter] null means production, and the host watches the real SIGINT and
/// SIGTERM. A non-null one means a test owns this process, so the host listens
/// to an empty stream instead: installing a handler there would take Ctrl-C
/// away from the test runner itself. [interrupts] overrides both, which is how
/// a test raises one.
Future<int> withProcessHost(
  Future<int> Function(ProcessStarter start, ProcessHost host) body, {
  ProcessStarter? starter,
  Stream<ProcessSignal>? interrupts,
}) async {
  final host = ProcessHost(
    start: starter ?? Process.start,
    interrupts:
        interrupts ?? (starter == null ? null : Stream<ProcessSignal>.empty()),
  );
  try {
    // `interrupted` completes with 130 once the children are signalled. No
    // summary is printed on that path, exactly as fablum's
    // `trap 'exit 2' INT TERM` (`run_all_tests.sh:128`) prints none.
    return await Future.any([body(host.start, host), host.interrupted]);
  } finally {
    await host.dispose();
  }
}

/// A pid's descendants, deepest first.
///
/// The Dart half of fablum's `kill_tree`
/// (`scripts/run_integration_tests.sh:115-121`). Signalling a parent first
/// leaves a grandchild alive long enough to inherit `init` and keep a device,
/// a Gradle daemon or a simulator busy, which is what the bash original was
/// written to stop. Dart has no branch subshell, but `flutter` is a shell
/// script that runs the Dart snapshot as a child, and Gradle and `xcodebuild`
/// nest the same way, so the walk survives the port.
Future<List<int>> descendantsDeepestFirst(
  int pid,
  ProcessStarter starter,
) async {
  final found = await capture(starter, 'pgrep', ['-P', '$pid']);
  final order = <int>[];
  for (final child
      in const LineSplitter()
          .convert(found.stdout)
          .map(int.tryParse)
          .whereType<int>()) {
    order
      ..addAll(await descendantsDeepestFirst(child, starter))
      ..add(child);
  }
  return order;
}

/// Runs [executable] to completion and returns everything it produced.
///
/// Goes through [starter] like every other spawn, so a suite fakes a probe
/// the same way it fakes a suite.
///
/// A tool that is not installed comes back as a non-zero `exitCode` with the
/// OS message in `stderr`, never as a thrown [ProcessException]. Every caller
/// is probing for something that may be absent — no Xcode, no emulator, no
/// JDK — and a probe's answer is a result, not an exception. Throwing would
/// have each caller wrap this in a `try` that re-invents the same verdict.
Future<({int exitCode, String stdout, String stderr})> capture(
  ProcessStarter starter,
  String executable,
  List<String> arguments, {
  String? workingDirectory,
  Map<String, String>? environment,
  Duration timeout = captureDeadline,
}) async {
  final Process process;
  try {
    process = await starter(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
    );
  } on ProcessException catch (error) {
    // errorCode is the OS number — ENOENT for an executable that is not
    // there. It is 0 when the platform gave none, and 0 would read as
    // success, so that case takes 1.
    return (
      exitCode: error.errorCode == 0 ? 1 : error.errorCode,
      stdout: '',
      stderr: error.message,
    );
  }
  // Both streams drained concurrently: a child writing more than a pipe
  // buffer to stderr blocks forever if only stdout is read.
  //
  // Bounded, because every command begins with one of these. `flutter
  // devices --machine` is the first thing a run does, and an orphaned
  // `flutter_tester` from an earlier run makes it hang — the shell reaped
  // those on exit (`run_all_tests.sh:120-128`: "they make `flutter devices`
  // hang and hold onto ports"), carina does not, and this epic measured one
  // alive 34 minutes. The suite deadlines sit downstream of here, so without
  // this a probe hangs ahead of anything that could time it out.
  try {
    final collected = await Future.wait([
      process.stdout.transform(const Utf8Decoder(allowMalformed: true)).join(),
      process.stderr.transform(const Utf8Decoder(allowMalformed: true)).join(),
    ]).timeout(timeout);
    return (
      exitCode: await process.exitCode.timeout(timeout),
      stdout: collected[0],
      stderr: collected[1],
    );
  } on TimeoutException {
    await killTree(process, starter);
    return (
      exitCode: 1,
      stdout: '',
      stderr:
          '$executable did not answer within '
          '${timeout.inSeconds}s and was killed with its children.',
    );
  }
}
