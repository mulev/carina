import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

/// One run's log directory, under `<appRoot>/test_logs/<kind>/`.
///
/// The directory name carries this process's pid as well as the timestamp.
/// Fablum names its directory from the timestamp alone
/// (`scripts/run_native_unit_tests.sh:101`), so two runs starting in the same
/// second — which is what a parallel dispatch produces — write into one
/// directory and overwrite each other's logs.
class RunLog {
  RunLog._(this.directory, this._summaryFile);

  /// Creates `<appRoot>/test_logs/<kind>/run_<yyyyMMdd_HHmmss>_<pid>/`.
  ///
  /// [kind] is the suite family: `unit`, `native`, `integration`, `all`. It
  /// matches the split fablum keeps across three `LOG_BASE` values.
  ///
  /// [now] and [processId] are injectable so a suite can assert the name.
  /// The stamp is `date +%Y%m%d_%H%M%S`, so a developer moving between an old
  /// fablum log tree and a carina one reads the same names.
  static RunLog create({
    required String appRoot,
    required String kind,
    DateTime? now,
    int? processId,
  }) {
    final stamp = logStamp(now ?? DateTime.now());
    final directory = Directory(
      p.join(appRoot, 'test_logs', kind, 'run_${stamp}_${processId ?? pid}'),
    )..createSync(recursive: true);
    return RunLog._(directory, _emptyFile(directory, 'summary'));
  }

  /// The run directory, created on disk.
  final Directory directory;

  final File _summaryFile;

  /// The summary file, open for append.
  ///
  /// Verdict lines and failure tails go here; a child's own output does not —
  /// that is what [fileFor] is for.
  ///
  /// Opened synchronously on first access. A `File.openWrite` sink opens on
  /// the I/O thread, and a flush with nothing written returns before that
  /// open has run, so a run directory deleted right after — a torn-down
  /// test, an interrupted run — failed the open later, uncaught.
  late final IOSink summary = IOSink(
    _AppendConsumer(_summaryFile.openSync(mode: FileMode.append)),
  );

  /// `<directory>/<name>.log` — one child process's full, unfiltered output.
  File fileFor(String name) => File(p.join(directory.path, '$name.log'));

  /// The same directory with `<name>_summary.log` as its [summary].
  ///
  /// The seam is `LOG_TARGET` in bash
  /// (`scripts/run_integration_tests.sh:149-151`), used to give each parallel
  /// branch its own file: two concurrent branches interleaving into one
  /// summary produce something nobody can read. The file is created empty on
  /// the spot, so a deterministic merge in creation order still finds both
  /// files when a branch dies before it logs anything.
  RunLog branch(String name) =>
      RunLog._(directory, _emptyFile(directory, '${name}_summary'));

  static File _emptyFile(Directory directory, String name) =>
      File(p.join(directory.path, '$name.log'))..createSync();
}

/// Appends every chunk to a file that is already open.
class _AppendConsumer implements StreamConsumer<List<int>> {
  _AppendConsumer(this._file);

  final RandomAccessFile _file;

  @override
  Future<void> addStream(Stream<List<int>> stream) =>
      stream.forEach(_file.writeFromSync);

  @override
  Future<void> close() async => _file.closeSync();
}

/// [at] as `date +%Y%m%d_%H%M%S` spells it.
///
/// One formatter for both log layouts: a run directory's name and the flat
/// `test_logs/debug_output/<stamp>.log` transcript `carina run` opens. A
/// developer moving between an old fablum log tree and a carina one reads
/// the same names.
String logStamp(DateTime at) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${at.year}${two(at.month)}${two(at.day)}_'
      '${two(at.hour)}${two(at.minute)}${two(at.second)}';
}

/// A duration as a run summary prints it: `2m 7s`, or `47s` under a minute.
///
/// The port of `fmt_dur` (`fablum/scripts/run_all_tests.sh:141-148`). Whole
/// seconds, because the figure is read next to a suite name, not measured;
/// Dart's own `Duration.toString()` renders `0:02:07.000000`.
String formatDuration(Duration elapsed) {
  final seconds = elapsed.inSeconds;
  if (seconds < 60) return '${seconds}s';
  return '${seconds ~/ 60}m ${seconds % 60}s';
}
