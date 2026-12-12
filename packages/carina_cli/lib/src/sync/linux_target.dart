import 'dart:io';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'assignment_rewrite.dart';
import 'file_edit.dart';
import 'sync_report.dart';
import 'sync_target.dart';

/// Writes the app identity into the Linux runner.
///
/// Both GTK title calls are rewritten. fablum's survived a six-phase rename
/// that updated every other platform, which is the whole argument for a tool
/// that enumerates instead of a developer who remembers.
class LinuxTarget implements SyncTarget {
  /// The writer `carina sync` registers for `linux`.
  const LinuxTarget();

  @override
  String get id => 'linux';

  @override
  bool isPresent(TargetApp app) =>
      Directory(app.platformDir('linux')).existsSync();

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) {
    final identity = config.app;
    final cmake = FileEdit(app.linuxCmake)
      ..set(
        'BINARY_NAME',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.cmakeSet,
          key: 'BINARY_NAME',
          value: identity.name,
        ),
      )
      ..set(
        'APPLICATION_ID',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.cmakeSet,
          key: 'APPLICATION_ID',
          value: identity.applicationId,
        ),
      );
    final application = FileEdit(app.linuxApplication)
      ..set(
        'gtk_header_bar_set_title',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.quotedArgument,
          key: 'gtk_header_bar_set_title(header_bar, ',
          value: identity.displayName,
        ),
      )
      ..set(
        'gtk_window_set_title',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.quotedArgument,
          key: 'gtk_window_set_title(window, ',
          value: identity.displayName,
        ),
      );
    return [?cmake.change, ?application.change];
  }
}
