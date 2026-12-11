import 'dart:convert';
import 'dart:io';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'assignment_rewrite.dart';
import 'file_edit.dart';
import 'sync_report.dart';
import 'sync_target.dart';

/// Writes the app identity into the web runner.
///
/// `index.html` gets anchored spans rather than a parse: `package:html` would
/// drop the `$FLUTTER_BASE_HREF` comment block that `flutter build web`
/// substitutes into. `manifest.json` is the one file a real round-trip is both
/// safe and simpler for, because JSON has no comments to lose.
class WebTarget implements SyncTarget {
  /// The writer `carina sync` registers for `web`.
  const WebTarget();

  @override
  String get id => 'web';

  @override
  bool isPresent(TargetApp app) =>
      Directory(app.platformDir('web')).existsSync();

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) {
    final identity = config.app;
    final displayName = _html.convert(identity.displayName);
    final description = _html.convert(identity.description);
    final index = FileEdit(app.webIndex)
      ..set('title', (source) => _title(source, displayName))
      ..set(
        'apple-mobile-web-app-title',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.quotedArgument,
          key: 'name="apple-mobile-web-app-title" content=',
          value: displayName,
        ),
      )
      ..set(
        'description',
        (source) => rewriteAssignment(
          source,
          dialect: AssignmentDialect.quotedArgument,
          key: 'name="description" content=',
          value: description,
        ),
      );
    final manifest = FileEdit(app.webManifest)
      ..set(
        'name, short_name, description',
        (source) => _manifest(source, identity),
      );
    return [?index.change, ?manifest.change];
  }
}

/// Sets the document title, which no quoted-value dialect can address.
String? _title(String source, String value) {
  final match = _titleElement.firstMatch(source);
  if (match == null || match[2] == value) return null;
  return source.replaceRange(
    match.start,
    match.end,
    '${match[1]}$value${match[3]}',
  );
}

/// Re-encodes the manifest, reproducing the indent and the trailing newline
/// the file already uses rather than assuming Flutter's template.
String? _manifest(String source, CarinaAppIdentity identity) {
  final decoded = jsonDecode(source) as Map<String, dynamic>;
  decoded['name'] = identity.displayName;
  decoded['short_name'] = identity.displayName;
  decoded['description'] = identity.description;
  final indent = _firstIndent.firstMatch(source)?.group(1) ?? '    ';
  final encoded = JsonEncoder.withIndent(indent).convert(decoded);
  final result = source.endsWith('\n') ? '$encoded\n' : encoded;
  return result == source ? null : result;
}

const _html = HtmlEscape(HtmlEscapeMode.attribute);
final _titleElement = RegExp(r'(<title>)([^<]*)(</title>)');
final _firstIndent = RegExp('\n([ \t]+)"');
