import 'dart:io';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'assignment_rewrite.dart';
import 'copyright_line.dart';
import 'file_edit.dart';
import 'sync_report.dart';
import 'sync_target.dart';

/// Writes the app identity into the Windows runner.
class WindowsTarget implements SyncTarget {
  /// The writer `carina sync` registers for `windows`.
  const WindowsTarget();

  @override
  String get id => 'windows';

  @override
  bool isPresent(TargetApp app) =>
      Directory(app.platformDir('windows')).existsSync();

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) {
    final identity = config.app;
    final cmake = FileEdit(app.windowsCmake)
      ..set(
        'project',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.cmakeProject,
          key: 'project',
          value: identity.name,
        ),
      )
      ..set(
        'BINARY_NAME',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.cmakeSet,
          key: 'BINARY_NAME',
          value: identity.name,
        ),
      );
    final resource = FileEdit(app.windowsResource);
    for (final entry in {
      'CompanyName': identity.organization,
      'FileDescription': identity.displayName,
      'InternalName': identity.name,
      'OriginalFilename': '${identity.name}.exe',
      'ProductName': identity.displayName,
    }.entries) {
      resource.set(
        entry.key,
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.winResourceValue,
          key: entry.key,
          value: entry.value,
        ),
      );
    }
    resource.set(
      'LegalCopyright',
      (source) => rewriteAssignment(
        source,
        dialect: AssignmentDialect.winResourceValue,
        key: 'LegalCopyright',
        value: identity.organization,
        transform: (existing) => copyrightLine(existing, identity.organization),
      ),
    );
    final main = FileEdit(app.windowsMain)
      ..set(
        'window.Create',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.quotedArgument,
          key: 'window.Create(',
          value: identity.displayName,
        ),
      );
    return [?cmake.change, ?resource.change, ?main.change];
  }
}
