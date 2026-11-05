import 'package:carina_cli/src/doctor/doctor_finding.dart';
import 'package:carina_cli/src/doctor/stale_identity_checks.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/sync/identity_sync.dart';
import 'package:carina_cli/src/sync/stale_identity_scan.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  const scan = StaleIdentityScan();

  /// Writes the declared identity into the tree, so what is left is only what
  /// sync could not fix — the same setup `stale_identity_scan_test.dart` uses.
  void sync(TargetApp app) =>
      IdentitySync(app, configOf(app)).run(staleCheck: false);

  /// The fixture tree renamed to komiro and synced, which leaves the scan a
  /// known set of artifacts to report.
  TargetApp renamedApp() {
    final app = copyAppTree();
    renameToKomiro(app);
    sync(app);
    return app;
  }

  group('checkStaleIdentity', () {
    test('reports nothing on a tree whose identity is consistent', () {
      final app = copyAppTree();
      sync(app);
      // The fixture's own `.iml` files are named for the app and the scan
      // skips them unaided; only the workflow's hand-written token survives
      // a sync, so clearing it is what makes "nothing left" true here.
      editFile(
        p.join(app.root, '.github', 'workflows', 'test.yml'),
        'flags: epist',
        'flags: fablum',
      );
      expect(checkStaleIdentity(configOf(app), app), isEmpty);
    });

    test("carries the scan's own path, detail and fix, one each", () {
      final app = renamedApp();
      final config = configOf(app);

      final findings = checkStaleIdentity(config, app);

      // Compared against the scan's output rather than a hand-written string:
      // a literal here would keep passing while the doctor and sync drifted
      // apart, which is the defect this check exists to prevent.
      final artifacts = scan.run(app, config);
      expect(artifacts, isNotEmpty);
      expect(findings, hasLength(artifacts.length));
      for (final (index, artifact) in artifacts.indexed) {
        expect(findings[index].title, artifact.path);
        expect(findings[index].detail, artifact.detail);
        expect(findings[index].fix, artifact.fix);
      }
    });

    test('reports every artifact as a warning', () {
      final app = renamedApp();

      final findings = checkStaleIdentity(configOf(app), app);

      expect(findings, isNotEmpty);
      expect(
        findings.map((f) => f.severity),
        everyElement(DoctorSeverity.warning),
        reason:
            "a leftover is a developer's decision, not a failure; an error "
            'would turn carina doctor red for every app mid-rename',
      );
    });
  });
}
