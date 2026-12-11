import 'dart:io';

import 'package:carina_cli/src/doctor/doctor_finding.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/doctor/test_rig_checks.dart';
import 'package:carina_cli/src/sync/test_rig_target.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

/// The fixture app, declaring the runner facet, with the rig synced into it.
Future<TargetApp> _syncedApp() async {
  final app = copySampleApp();
  declareFacets(app, 'runners');
  final sync = await runCarina(['sync', '--root', app.root]);
  expect(sync.code, 0, reason: sync.out);
  return app;
}

/// `scripts/build_number.sh` inside [app].
String _script(TargetApp app) => app.testRigFile('scripts/build_number.sh');

Future<List<DoctorFinding>> _findings(TargetApp app) async {
  final config = configOf(app);
  return checkTestRig(await TestRigTarget.render(config), config, app);
}

void main() {
  group('checkTestRig', () {
    test('reports nothing on a tree carina sync just wrote', () async {
      expect(await _findings(await _syncedApp()), isEmpty);
    });

    test('reports an edited script, as a warning', () async {
      final app = await _syncedApp();
      editFile(_script(app), '#!/usr/bin/env bash', '#!/bin/bash');

      final findings = await _findings(app);

      expect(findings, hasLength(1));
      expect(findings.single.severity, DoctorSeverity.warning);
      expect(findings.single.title, contains('scripts/build_number.sh'));
      expect(findings.single.fix, 'carina sync');
      expect(findings.single.detail, contains('1 of '));
      expect(findings.single.detail, contains('lines differ'));
    });

    test(
      'reports an edited validate, which is placed and never edited',
      () async {
        final app = await _syncedApp();
        final validate = File(app.validateRunner);
        validate.writeAsStringSync('${validate.readAsStringSync()}# local\n');

        final findings = await _findings(app);

        expect(findings, hasLength(1));
        expect(findings.single.title, contains('validate'));
        expect(findings.single.severity, DoctorSeverity.warning);
      },
    );

    test('reports a rig file the app does not have', () async {
      final app = await _syncedApp();
      File(_script(app)).deleteSync();

      final findings = await _findings(app);

      expect(findings, hasLength(1));
      expect(findings.single.title, contains('scripts/build_number.sh'));
      expect(findings.single.detail, contains('does not have it'));
    });

    test('reports nothing when carina.yaml declares no scripts', () async {
      // Opt-in: with no scripts: key the target owns nothing, so there is
      // nothing to have drifted. A fixture app that never asked for the rig
      // must not be told it is missing one.
      expect(await _findings(copySampleApp()), isEmpty);
    });
  });
}
