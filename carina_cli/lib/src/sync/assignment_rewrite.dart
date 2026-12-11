/// How one config dialect spells `KEY <separator> VALUE`.
///
/// Each pattern captures three groups — `prefix`, `value`, `suffix` — so a
/// rewrite replaces the value span and leaves the indentation, the separator
/// and anything trailing exactly as the file had them.
enum AssignmentDialect {
  /// An Xcode build setting: `\tKEY = value;`.
  xcodeSetting(r'(?<prefix>^\s*%KEY% = )(?<value>[^;\n]*)(?<suffix>;\s*$)'),

  /// An `.xcconfig` line: `KEY = value`, unquoted to end of line.
  xcconfig(r'(?<prefix>^%KEY% = )(?<value>.*)(?<suffix>$)'),

  /// A Kotlin DSL assignment: `key = "value"`.
  kotlinDsl(r'(?<prefix>^\s*%KEY% = ")(?<value>[^"]*)(?<suffix>"\s*$)'),

  /// A CMake variable: `set(KEY "value")`.
  cmakeSet(r'(?<prefix>^set\(%KEY% ")(?<value>[^"]*)(?<suffix>"\)\s*$)'),

  /// A CMake project declaration: `project(value LANGUAGES CXX)`. The key is
  /// unused — the anchor is the `project(` call itself.
  cmakeProject(
    r'(?<prefix>^project\()(?<value>[^\s)]+)(?<suffix>\s+LANGUAGES.*$)',
  ),

  /// A Windows resource entry: `VALUE "KEY", "value" "\0"`.
  winResourceValue(
    r'(?<prefix>^\s*VALUE "%KEY%", ")(?<value>[^"]*)(?<suffix>".*$)',
  ),

  /// A quoted string following a fixed anchor, which covers a C++ call
  /// argument (`window.Create(L"value"`), a GTK title call and an XML
  /// attribute (`android:label="value"`). The key is the whole anchor.
  quotedArgument(r'(?<prefix>%KEY%L?")(?<value>[^"]*)(?<suffix>")');

  const AssignmentDialect(this.pattern);

  /// The regular expression, with `%KEY%` standing in for the escaped key.
  final String pattern;
}

/// Returns [source] with every [key] assignment set to [value], or `null` when
/// the key does not occur or every occurrence already holds it.
///
/// A `null` is the caller's signal to skip the write. Replacing the value span
/// inside an existing assignment — rather than a token across the file — is
/// what makes a second run a no-op by construction: feed back a value the file
/// already holds and nothing matches.
///
/// [transform] receives the matched value and returns the replacement, for the
/// two cases a flat value cannot express: an Xcode target suffix the tool did
/// not choose, and a copyright year the file already carries.
String? rewriteAssignment(
  String source, {
  required AssignmentDialect dialect,
  required String key,
  required String value,
  String Function(String existing)? transform,
}) {
  final pattern = RegExp(
    dialect.pattern.replaceAll('%KEY%', RegExp.escape(key)),
    multiLine: true,
  );
  var changed = false;
  final rewritten = source.replaceAllMapped(pattern, (match) {
    final groups = match as RegExpMatch;
    final existing = groups.namedGroup('value')!;
    final replacement = transform == null ? value : transform(existing);
    if (replacement != existing) changed = true;
    return '${groups.namedGroup('prefix')}$replacement'
        '${groups.namedGroup('suffix')}';
  });
  return changed ? rewritten : null;
}
