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
  SuiteRunner({required this._starter, required this._log, IOSink? terminal})
    : _terminal = terminal ?? stdout;

  final ProcessStarter _starter;
  final RunLog _log;
  final IOSink _terminal;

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
    final process = await _starter(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
    );
    // Both streams, because `2>&1 |` is what every fablum pipeline does: a
    // compiler error on stderr belongs in the same log, in place.
    await Future.wait([
      _pump(process.stdout, sink, tail, noise, prefix),
      _pump(process.stderr, sink, tail, noise, prefix),
    ]);
    final code = await process.exitCode;
    await sink.flush();
    await sink.close();
    final elapsed = DateTime.now().difference(started);

    final verdict = code == 0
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
