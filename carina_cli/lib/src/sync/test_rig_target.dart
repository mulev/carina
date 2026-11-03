import 'dart:io';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'file_edit.dart';
import 'gradle_test_dependencies.dart';
import 'sync_report.dart';
import 'sync_target.dart';
import 'test_rig_templates.dart';

/// Writes the test-rig files `carina.yaml`'s `scripts:` key declares.
///
/// Holds the rendered templates rather than rendering them, because rendering
/// is asynchronous and [SyncTarget.apply] is not. Construct one with
/// [TestRigTarget.render] in production; a case passes the map directly.
class TestRigTarget implements SyncTarget {
  /// Compares [rendered] — brick-relative POSIX path → content — against disk.
  const TestRigTarget(this.rendered);

  /// Renders what [config] declares, then holds it.
  static Future<TestRigTarget> render(CarinaYaml config) async =>
      TestRigTarget(await renderTestRigFiles(config));

  /// What the templates produce for this app, keyed by brick-relative path.
  final Map<String, String> rendered;

  @override
  String get id => 'scripts';

  /// Always true. These files have no project directory to look for: they are
  /// written relative to the app root, which the run already resolved, and a
  /// facet nobody declared renders nothing to write.
  @override
  bool isPresent(TargetApp app) => true;

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) {
    final changes = <SyncChange>[];
    for (final relative in ownedTestRigPaths(config)) {
      final after = rendered[relative];
      if (after == null) continue;
      final file = File(app.testRigFile(relative));
      final before = file.existsSync() ? file.readAsStringSync() : '';
      if (before == after) continue;
      changes.add(
        SyncChange.write(
          file.path,
          before: before,
          after: after,
          summary: before.isEmpty
              ? 'missing; written from the carina_app template'
              : 'differs from the carina_app template',
          executable: executableTestRigFile(relative),
        ),
      );
    }
    return [...changes, ?_junitDependency(app)];
  }

  /// The JUnit line the rendered Kotlin unit test needs to compile.
  ///
  /// Gated on that test being rendered, which is both halves of the question:
  /// an app that does not declare `native` renders it not at all, and one that
  /// declares no Android platform renders it out of a false section.
  ///
  /// Not a rendered template: `android/app/build.gradle.kts` belongs to the
  /// app and carries its own namespace, applicationId and signing config, so
  /// this adds one line to what is there instead of replacing it. A file that
  /// is not there yields no change, which is how an app with no `android/`
  /// directory needs no presence check here.
  SyncChange? _junitDependency(TargetApp app) {
    if (!rendered.containsKey(kotlinUnitTest)) return null;
    final gradle = FileEdit(app.androidGradle)
      ..set('testImplementation junit', addJunitTestDependency);
    return gradle.change;
  }
}
