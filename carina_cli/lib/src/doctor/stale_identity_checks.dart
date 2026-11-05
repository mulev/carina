import '../schema/carina_yaml.dart';
import '../sync/stale_identity_scan.dart';
import 'doctor_finding.dart';
import 'target_app.dart';

/// Reports every artifact the stale scan found, as a warning.
///
/// The same scan `carina sync` runs, so the two commands cannot disagree
/// about a tree. Warning, never error, for the reason `SyncReport.exitCode`
/// gives: a leftover is a developer's decision, not a failure, and a doctor
/// that exits 1 on one would fail every app mid-rename.
List<DoctorFinding> checkStaleIdentity(
  CarinaYaml config,
  TargetApp app, {
  StaleIdentityScan scan = const StaleIdentityScan(),
}) => [
  for (final artifact in scan.run(app, config))
    DoctorFinding.warning(
      artifact.path,
      detail: artifact.detail,
      fix: artifact.fix,
    ),
];
