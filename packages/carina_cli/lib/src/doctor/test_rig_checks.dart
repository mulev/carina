import 'dart:math';

import 'package:path/path.dart' as p;

import '../schema/carina_yaml.dart';
import '../sync/test_rig_target.dart';
import 'doctor_finding.dart';
import 'target_app.dart';

/// Reports every test-rig file whose bytes are not what carina renders now.
///
/// The comparison is [TestRigTarget]'s own: it emits a change only for a file
/// whose bytes differ from the rendered template, so every change it returns
/// is drift. This check only decides how to say it.
///
/// Warning, never error, for the reason the pubspec-block check warns: an app
/// may have edited its scaffolding on purpose — a project-specific assertion
/// in the XCTest case, an extra line in the build-number script — and a carina
/// release that re-renders one of them would otherwise turn `carina doctor`
/// red for every app that has not re-synced yet. `validate` is the one a
/// warning here is usually worth acting on: it is placed and never edited, so
/// a difference means this app is running a runner carina no longer ships.
List<DoctorFinding> checkTestRig(
  TestRigTarget rig,
  CarinaYaml config,
  TargetApp app,
) => [
  for (final change in rig.apply(app, config))
    DoctorFinding.warning(
      '${p.relative(change.path, from: app.root)} is not what carina renders',
      detail: change.before.isEmpty
          ? 'the app does not have it; carina.yaml declares the scripts '
                'facet that owns it'
          : _lineDifference(change.before, change.after),
      fix: 'carina sync',
    ),
];

/// How far the app's copy sits from the template, in lines.
///
/// Positional, not a real diff: the number exists to say "one line" apart from
/// "a different file", and an edit distance would cost a diff algorithm to say
/// the same thing to the same reader.
String _lineDifference(String before, String after) {
  final mine = before.split('\n');
  final template = after.split('\n');
  var differing = (mine.length - template.length).abs();
  for (var i = 0; i < min(mine.length, template.length); i++) {
    if (mine[i] != template[i]) differing++;
  }
  return '$differing of ${template.length} lines differ from the template';
}
