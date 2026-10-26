import 'assignment_rewrite.dart';

/// The reverse-DNS prefix every bundle id in [source] shares, or `null`.
///
/// Read off the tree rather than off config, so sync is correct on a project
/// nobody has synced before — which is every project, once. Trailing segments
/// that are not reverse-DNS are Xcode *target* names (`RunnerTests`,
/// `FablumIntents`) and are dropped: a project whose only configuration is the
/// test target still yields the app's own prefix.
String? xcodeBundleIdPrefix(String source) {
  final values = _bundleIds
      .allMatches(source)
      .map((match) => match.namedGroup('value')!.trim())
      .toList();
  if (values.isEmpty) return null;
  var shared = values.first.split('.');
  for (final value in values.skip(1)) {
    final other = value.split('.');
    var common = 0;
    while (common < shared.length &&
        common < other.length &&
        shared[common] == other[common]) {
      common++;
    }
    shared = shared.sublist(0, common);
  }
  while (shared.isNotEmpty && !_dnsSegment.hasMatch(shared.last)) {
    shared.removeLast();
  }
  return shared.length < 2 ? null : shared.join('.');
}

/// Rewrites every bundle identifier and display name in an Xcode project.
///
/// Returns `null` when the project holds no bundle id, or when every setting
/// already carries the declared values.
///
/// A target suffix is preserved rather than renamed: renaming an Xcode target
/// means renaming its group, its directory and its `INFOPLIST_FILE` with it,
/// which is a project-structure change and not identity propagation. The stale
/// scan reports what is left.
String? rewriteXcodeProject(
  String source, {
  required String bundleId,
  required String displayName,
}) {
  final previous = xcodeBundleIdPrefix(source);
  if (previous == null) return null;
  final ids = rewriteAssignment(
    source,
    dialect: AssignmentDialect.xcodeSetting,
    key: 'PRODUCT_BUNDLE_IDENTIFIER',
    value: bundleId,
    transform: (existing) => existing.startsWith('$previous.')
        ? '$bundleId.${existing.substring(previous.length + 1)}'
        : bundleId,
  );
  final names = rewriteAssignment(
    ids ?? source,
    dialect: AssignmentDialect.xcodeSetting,
    key: 'INFOPLIST_KEY_CFBundleDisplayName',
    value: displayName,
  );
  return names ?? ids;
}

final _bundleIds = RegExp(
  r'^\s*PRODUCT_BUNDLE_IDENTIFIER = (?<value>[^;\n]*);',
  multiLine: true,
);
final _dnsSegment = RegExp(r'^[a-z][a-z0-9_]*$');
