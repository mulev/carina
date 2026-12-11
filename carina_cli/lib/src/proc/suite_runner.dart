import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'process_host.dart';
import 'run_log.dart';
import 'suite_verdict.dart';

/// The last lines kept for a failure dump.
///
/// `run_native_unit_tests.sh:168` prints 40; the integration runner prints the
/// whole filtered log (`run_integration_tests.sh:405`), which on a failed
/// device run is megabytes. The bounded form is taken: the log file holds
/// everything either way, and the tail is the part that fits a terminal.
const _tailLines = 40;

/// How long one suite's child may run before its process tree is killed.
///
/// The longest single child this epic has measured is the example's iOS
/// device phase at 30m 20s (`phase_07_orchestrator.md:820-823`); fablum's
/// unit suite passes in 5m 5s. 45 minutes clears both and bounds the wait
/// fablum's shell runners never bounded at all. It does not make a slow
/// suite fast: a suite that legitimately needs longer passes its own, as the
/// native one does.
const defaultSuiteTimeout = Duration(minutes: 45);

/// How long the abandoned output pumps get after a kill.
///
/// A killed child closes its streams in milliseconds. This exists so a kill
/// that did not land cannot hang the runner a second time, in the one place
/// the first hang was already the defect.
const _drainGrace = Duration(seconds: 5);

/// Runs one child process at a time and reports the verdict its exit code
/// states.
///
/// The port of fablum's `run_test` (`scripts/run_integration_tests.sh:364-409`)
/// and `run_suite` (`scripts/run_all_tests.sh:183-210`), which are the same
/// function written twice. The log file gets everything, the terminal gets the
/// filtered view, and nothing parses output: a suite that prints "All tests
/// passed!" and exits 1 failed.
class SuiteRunner {
  /// `starter` is where children come from — pass `ProcessHost.start` and
  /// every suite is tracked for cleanup. [terminal] is injectable so a suite
  /// can read back the filtered stream; it defaults to `stdout`.
  ///
  /// [timeout] bounds one child, and `killPid` is the seam [killTree] signals
  /// a grandchild through. Both are on the constructor rather than on [run],
  /// whose signature is frozen: a suite that needs a different deadline
  /// already builds its own runner.
  SuiteRunner({
    required this._starter,
    required this._log,
    IOSink? terminal,
    this._timeout = defaultSuiteTimeout,
    this._killPid = Process.killPid,
  }) : _terminal = terminal ?? stdout;

  final ProcessStarter _starter;
  final RunLog _log;
  final IOSink _terminal;
  final Duration _timeout;
  final bool Function(int pid) _killPid;

  /// Runs one child and returns its verdict.
  ///
  /// [noise] filters the terminal stream only; the file [logName] names keeps
  /// every byte. Passing none is fablum's `--verbose`. [tag] prefixes the
  /// terminal stream so two concurrent branches stay readable.
  Future<SuiteVerdict> run({
    required String label,
    required String logName,
    required String executable,
    required List<String> arguments,
    String? workingDirectory,
    Map<String, String>? environment,
    RegExp? noise,
    String? tag,
  }) async {
    final prefix = tag ?? '';
    _line('');
    _line('$prefix▶  $label');
    _line('$prefix\$ $executable ${arguments.join(' ')}');

    final started = DateTime.now();
    final logFile = _log.fileFor(logName);
    final sink = logFile.openWrite();
    final tail = ListQueue<String>();
    final Process process;
    try {
      process = await _starter(
        executable,
        arguments,
        workingDirectory: workingDirectory,
        environment: environment,
      );
    } on ProcessException catch (error) {
      // A probe reports an absent tool as an exit code (`capture`); a suite
      // has a sink open and a caller with cleanup still to do, so it reports
      // a verdict. Throwing from here leaked the sink, skipped the device
      // cleanup that runs after the app state was wiped, and exited 255.
      await sink.close();
      return SuiteVerdict.notRun(
        label,
        '$executable could not be started: ${error.message}',
        logFile: logFile,
      );
    }
    // Both streams, because `2>&1 |` is what every fablum pipeline does: a
    // compiler error on stderr belongs in the same log, in place.
    final drained = Future.wait([
      _pump(process.stdout, sink, tail, noise, prefix),
      _pump(process.stderr, sink, tail, noise, prefix),
    ]);
    var code = 0;
    var timedOut = false;
    try {
      await drained.timeout(_timeout);
      // One deadline, not two: the streams closing means the child is about
      // to be reaped, and the clock has been running since it started.
      code = await process.exitCode.timeout(
        _timeout - DateTime.now().difference(started),
      );
    } on TimeoutException {
      timedOut = true;
      await killTree(process, _starter, killPid: _killPid);
      await drained.timeout(_drainGrace, onTimeout: () => const <void>[]);
    }
    await sink.flush();
    await sink.close();
    final elapsed = DateTime.now().difference(started);

    final verdict = timedOut
        ? SuiteVerdict.notRun(
            label,
            'timed out after ${formatDuration(_timeout)} — the process tree '
            'was killed. Raise this suite\'s timeout if the machine is '
            'legitimately slower.',
            duration: elapsed,
            logFile: logFile,
          )
        : code == 0
        ? SuiteVerdict.passed(label, duration: elapsed, logFile: logFile)
        : SuiteVerdict.failed(
            label,
            exitCode: code,
            duration: elapsed,
            logFile: logFile,
          );
    _line('$prefix${verdict.message}');
    if (verdict.isFailure) {
      _line('$prefix   Last ${tail.length} lines of ${logFile.path}:');
      for (final line in tail) {
        _line('$prefix$line');
      }
    }
    return verdict;
  }

  /// The `tee | grep -v` pair, with the tail filled on the way past so a
  /// failure never re-reads the file.
  Future<void> _pump(
    Stream<List<int>> bytes,
    IOSink log,
    ListQueue<String> tail,
    RegExp? noise,
    String prefix,
  ) => bytes
      // allowMalformed, because gradle and xcodebuild emit bytes that are not
      // UTF-8 and a decoder throwing mid-suite would lose the run.
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter())
      .forEach((line) {
        log.writeln(line);
        tail.addLast(line);
        if (tail.length > _tailLines) tail.removeFirst();
        if (noise == null || !noise.hasMatch(line)) {
          _terminal.writeln('$prefix$line');
        }
      });

  /// The bash `log()`: `echo | tee -a "$LOG_TARGET"`.
  void _line(String text) {
    _terminal.writeln(text);
    _log.summary.writeln(text);
  }
}
