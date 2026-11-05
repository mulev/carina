import '../schema/carina_yaml.dart';
import '../sync/stale_identity_scan.dart';
import 'doctor_finding.dart';
import 'target_app.dart';

/// Reports every artifact the stale scan found, as a warning.
///
/// The same scan `carina sync` runs, over the tree as it is now. The two
/// commands read it at different moments, and the difference is worth
/// knowing: sync scans *after* its writers, so it lists only what it could
/// not fix, while the doctor scans before them and so also names leftovers in
/// files sync owns — a Linux runner or a `.plist` still carrying an old
/// identity. Those disappear on the next `carina sync`; what survives one is
/// the developer's to resolve.
///
/// Warning, never error, for the reason `SyncReport.exitCode` gives: a
/// leftover is a developer's decision, not a failure, and a doctor that
/// exits 1 on one would fail every app mid-rename.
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
