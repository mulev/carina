import 'dart:io';

import 'run_log.dart';

/// How one suite ended.
///
/// A skip the caller asked for is a decision and exits 0; a skip the
/// environment forced means the run did not do what was asked, so it fails
/// and names the suite. Fablum's native runner violates that in one place
/// (`scripts/run_native_unit_tests.sh:352-353`, where a `skip` answer to the
/// JDK prompt leaves the exit code alone), and [notRun] is the constructor
/// that makes the same branch impossible to write here.
class SuiteVerdict {
  /// The suite ran and passed.
  const SuiteVerdict.passed(
    this.label, {
    this.duration = Duration.zero,
    this.logFile,
  }) : exitCode = 0,
       reason = '',
       _kind = _Kind.passed;

  /// The suite ran and failed with [exitCode].
  const SuiteVerdict.failed(
    this.label, {
    required this.exitCode,
    this.duration = Duration.zero,
    this.logFile,
  }) : reason = '',
       _kind = _Kind.failed;

  /// The caller asked for this suite to be left out — `--skip-ios`,
  /// `--unit-only`, fail-fast after an earlier failure. Not a failure.
  const SuiteVerdict.skipped(this.label, this.reason)
    : exitCode = 0,
      duration = Duration.zero,
      logFile = null,
      _kind = _Kind.skipped;

  /// The environment refused: no device, no JDK, no Xcode, a boot that
  /// failed, a deadline that passed. The suite was asked for and produced no
  /// result, so the run fails.
  ///
  /// [reason] says what stopped it and what makes the next run work — it is
  /// the whole remedy the developer gets, and the one place fablum keeps the
  /// `--skip-…` escape hatch visible
  /// (`scripts/run_integration_tests.sh:182-183`).
  ///
  /// [duration] and [logFile] are empty for every refusal that happens before
  /// a child exists. A timeout is the exception — it ran, and its partial
  /// output is the first thing to read — so both are optional rather than
  /// fixed.
  const SuiteVerdict.notRun(
    this.label,
    this.reason, {
    this.exitCode = 1,
    this.duration = Duration.zero,
    this.logFile,
  }) : _kind = _Kind.notRun;

  /// The suite's name, as a summary row prints it.
  final String label;

  /// What the child exited with, or 0 for a verdict with no child.
  final int exitCode;

  /// How long the child ran.
  final Duration duration;

  /// The file holding the child's full, unfiltered output.
  final File? logFile;

  /// Why the suite did not run; empty for the two that did.
  final String reason;

  final _Kind _kind;

  /// Whether the run must fail because of this verdict.
  ///
  /// [notRun] counts: a suite that was asked for and could not run is a
  /// failure, not a skip.
  bool get isFailure => _kind == _Kind.failed || _kind == _Kind.notRun;

  /// Whether a summary table prints this as a skip rather than as a result.
  ///
  /// Independent of [isFailure] on purpose, and [notRun] is where the two
  /// disagree: it reads as a skip in the table and as a failure in the exit
  /// code. Collapsing the two reads is exactly what `report_skip`
  /// (`scripts/run_integration_tests.sh:169-183`) exists to prevent — a green
  /// run hiding an unrun suite.
  bool get isSkipped => _kind == _Kind.skipped || _kind == _Kind.notRun;

  /// The one line a summary prints for this verdict.
  String get message => switch (_kind) {
    _Kind.passed => '✔ $label passed in ${formatDuration(duration)}',
    _Kind.failed =>
      '✘ $label FAILED (exit $exitCode) in ${formatDuration(duration)}',
    _Kind.skipped => '‣ $label — skipped ($reason)',
    _Kind.notRun =>
      'NOT RUN — $reason $label was requested, so this run '
          'fails.',
  };
}

/// One verdict for a group of them — a suite's answer, built from its
/// branches, or a branch's answer, built from its phases.
///
/// The rule that cannot be spelled as an exit code: **a group where nothing
/// ran never passes.** Collapsing branch verdicts to a number loses exactly
/// that state, and it comes back out as a pass — which is how
/// `carina test all --skip-android --skip-ios` reported `✔ PASS` for two
/// suites that did nothing (`carina-jri`).
///
/// [duration] is the group's wall clock, which only the caller can measure.
SuiteVerdict mergeVerdicts(
  String label,
  List<SuiteVerdict> parts, {
  Duration duration = Duration.zero,
}) {
  final failed = parts.any((part) => part.isFailure);
  if (parts.every((part) => part.isSkipped)) {
    // Nothing ran. Whether that fails the run is the caller/environment
    // distinction `notRun` and `skipped` already carry, one level down.
    final reason = [
      for (final part in parts) '${part.label}: ${part.reason}',
    ].join('; ');
    final why = reason.isEmpty ? 'nothing was requested' : reason;
    return failed
        ? SuiteVerdict.notRun(label, why, duration: duration)
        : SuiteVerdict.skipped(label, why);
  }
  return failed
      ? SuiteVerdict.failed(label, exitCode: 1, duration: duration)
      : SuiteVerdict.passed(label, duration: duration);
}

enum _Kind { passed, failed, skipped, notRun }
