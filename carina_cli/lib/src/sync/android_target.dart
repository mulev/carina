import 'dart:io';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'assignment_rewrite.dart';
import 'file_edit.dart';
import 'gradle_product_flavors.dart';
import 'gradle_test_dependencies.dart';
import 'sync_report.dart';
import 'sync_target.dart';

/// Writes the app identity into the Android runner, including the JUnit test
/// dependency the `native` rig needs and the product flavors the
/// `integration` rig needs.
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
    // The JUnit line the rendered Kotlin unit test compiles against. It joins
    // the identity rewrite rather than arriving as a second change to the same
    // file, because the later write of two would be computed from the bytes
    // before the earlier one landed and would drop it.
    //
    // `android/app/build.gradle.kts` is the app's own file, with its namespace,
    // applicationId and signing config, so this adds one line to what is there.
    // A module that already names a `junit:junit` coordinate yields no rewrite,
    // which is what keeps the second sync empty.
    if (config.scripts.contains('native')) {
      gradle.set('testImplementation junit', addJunitTestDependency);
    }
    // The integration rig builds `--flavor fixtures`, because the fixture
    // assets are gated on that flavor. Gradle emits no flavorless variant
    // once one exists, so the pair arrives together or not at all.
    if (config.scripts.contains('integration')) {
      gradle.set('productFlavors', addProductFlavors);
    }
    return [?manifest.change, ?gradle.change];
  }
}
