/// How much a finding matters, in the order the doctor prints them.
enum DoctorSeverity {
  /// The project disagrees with `carina.yaml`; `carina doctor` exits 1.
  error,

  /// The project still works, but something it declares will be overwritten
  /// or ignored.
  warning,
}

/// One doctor result: what was found, where, and the line that resolves it.
///
/// Every finding carries a [fix]. A diagnostic that names a problem without
/// naming its remedy sends the developer back to the docs, which is the
/// failure mode `carina doctor` exists to remove.
class DoctorFinding {
  /// A disagreement the app must resolve.
  const DoctorFinding.error(
    this.title, {
    required this.detail,
    required this.fix,
  }) : severity = DoctorSeverity.error;

  /// Something the app will lose or ignore, but which does not break it.
  const DoctorFinding.warning(
    this.title, {
    required this.detail,
    required this.fix,
  }) : severity = DoctorSeverity.warning;

  /// Whether this blocks the run or only reports.
  final DoctorSeverity severity;

  /// One line naming what disagrees.
  final String title;

  /// What was found, with the file and the two values. May span lines.
  final String detail;

  /// The command or edit that resolves it.
  final String fix;

  /// The indented block the doctor prints for this finding.
  String render() => [
    '  ${severity == DoctorSeverity.error ? '✗' : '!'} $title',
    for (final line in detail.split('\n')) '      $line',
    '      fix: $fix',
  ].join('\n');
}
