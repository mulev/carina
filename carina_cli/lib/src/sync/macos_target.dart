import 'dart:io';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'assignment_rewrite.dart';
import 'copyright_line.dart';
import 'file_edit.dart';
import 'sync_report.dart';
import 'sync_target.dart';
import 'xcode_project_rewrite.dart';

/// Writes the app identity into the macOS runner.
///
/// `macos/Runner/Info.plist` is never opened: every value in it resolves
/// through `$(PRODUCT_NAME)`, `$(PRODUCT_BUNDLE_IDENTIFIER)` or
/// `$(PRODUCT_COPYRIGHT)`, so the `AppInfo.xcconfig` write covers it —
/// `NSHumanReadableCopyright` included.
class MacosTarget implements SyncTarget {
  /// The writer `carina sync` registers for `macos`.
  const MacosTarget();

  @override
  String get id => 'macos';

  @override
  bool isPresent(TargetApp app) =>
      Directory(app.platformDir('macos')).existsSync();

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) {
    final identity = config.app;
    final settings = FileEdit(app.macosAppInfoXcconfig)
      ..set(
        'PRODUCT_NAME',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.xcconfig,
          key: 'PRODUCT_NAME',
          value: identity.displayName,
        ),
      )
      ..set(
        'PRODUCT_BUNDLE_IDENTIFIER',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.xcconfig,
          key: 'PRODUCT_BUNDLE_IDENTIFIER',
          value: identity.bundleId,
        ),
      )
      ..set(
        'PRODUCT_COPYRIGHT',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.xcconfig,
          key: 'PRODUCT_COPYRIGHT',
          value: identity.organization,
          transform: (existing) =>
              copyrightLine(existing, identity.organization),
        ),
      );
    final project = FileEdit(app.macosPbxproj)
      ..set(
        'PRODUCT_BUNDLE_IDENTIFIER',
        (source) => rewriteXcodeProject(
          source,
          bundleId: identity.bundleId,
          displayName: identity.displayName,
        ),
      );
    return [?settings.change, ?project.change];
  }
}
