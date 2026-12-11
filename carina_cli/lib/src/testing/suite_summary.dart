import '../proc/run_log.dart' show formatDuration;
import '../proc/suite_verdict.dart';

/// The consolidated block that closes a `carina test all` run.
///
/// The port of `fablum/scripts/run_all_tests.sh:303-325`, returning lines
/// instead of printing them so the command can tee them and a test can assert
/// them. One row per suite — including the skipped ones, so the table answers
/// "was native run?" and not only "did native pass?" — then the wall clock,
/// the log directory, and the verdict.
List<String> summaryLines(
  List<SuiteVerdict> verdicts, {
  required Duration wall,
  required String logDir,
}) => [
  '',
  '  Summary',
  for (final verdict in verdicts) _row(verdict),
  '',
  '  Total wall time: ${formatDuration(wall)}',
  '  Logs:            $logDir/',
  _verdictLine(verdicts),
];

/// One suite's row: what it did, how long it took, and where to read it.
///
/// Failure is read before skip, and the order is the whole point: a `notRun`
/// verdict answers yes to both, and it is a failure that happens to print no
/// duration — never a skip row that would hide an unrun suite in a green
/// table.
String _row(SuiteVerdict verdict) {
  final label = verdict.label.padRight(22);
  if (verdict.isFailure) {
    final where = verdict.logFile?.path ?? verdict.reason;
    final took = formatDuration(verdict.duration);
    return '  ✘ FAIL  $label  $took${where.isEmpty ? '' : '   $where'}';
  }
  if (verdict.isSkipped) return '  ‣ SKIP  $label  (${verdict.reason})';
  return '  ✔ PASS  $label  ${formatDuration(verdict.duration)}';
}

/// The one line `./validate` keeps as this row's ledger evidence.
///
/// `carina/validate:205-209` strips ANSI, drops every line with no word
/// character, keeps the last one left and cuts it at 120 columns. That line
/// is the only evidence the ledger carries for a green row, so it names the
/// outcome on its own, without the table above it.
String _verdictLine(List<SuiteVerdict> verdicts) {
  final failed = [
    for (final verdict in verdicts)
      if (verdict.isFailure) verdict.label,
  ];
  if (failed.isNotEmpty) return 'SUITES FAILED: ${failed.join(', ')}';
  final ran = [
    for (final verdict in verdicts)
      if (!verdict.isSkipped) verdict.label,
  ];
  // A green row whose evidence names no suite is not evidence. Reachable
  // without every selection flag being set — `--integration-only` plus both
  // platform skips leaves three skips and an all-excluded guard that never
  // fires. Exit 0 stays correct, since every skip was asked for.
  if (ran.isEmpty) return 'NO SUITE RAN: nothing was requested';
  return 'ALL RUN SUITES PASSED: ${ran.join(', ')}';
}
