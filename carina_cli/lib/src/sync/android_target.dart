import 'dart:io';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'assignment_rewrite.dart';
import 'file_edit.dart';
import 'sync_report.dart';
import 'sync_target.dart';

/// Writes the app identity into the Android runner.
///
/// `manifestPlaceholders` is left byte-identical: it names an app-owned class,
/// carina ships no business rule, and the stale scan reports it after a
/// rename instead.
class AndroidTarget implements SyncTarget {
  /// The writer `carina sync` registers for `android`.
  const AndroidTarget();

  @override
  String get id => 'android';

  @override
  bool isPresent(TargetApp app) =>
      Directory(app.platformDir('android')).existsSync();

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) {
    final identity = config.app;
    final manifest = FileEdit(app.androidManifest)
      ..set(
        'android:label',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.quotedArgument,
          key: 'android:label=',
          value: identity.displayName,
        ),
      );
    final gradle = FileEdit(app.androidGradle)
      ..set(
        'namespace',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.kotlinDsl,
          key: 'namespace',
          value: identity.applicationId,
        ),
      )
      ..set(
        'applicationId',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.kotlinDsl,
          key: 'applicationId',
          value: identity.applicationId,
        ),
      );
    return [?manifest.change, ?gradle.change];
  }
}
