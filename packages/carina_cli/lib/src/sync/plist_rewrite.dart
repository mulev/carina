/// Sets the `<string>` that follows `<key>[name]</key>`.
///
/// Returns `null` when the key is absent or already holds [value].
///
/// A two-line anchor rather than an XML parse: round-tripping through a parser
/// renormalizes attribute quoting and self-closing tags across the whole file,
/// which breaks byte-identity on the lines sync has no business touching — and
/// it keeps `package:xml` out of the dependency list.
String? rewritePlistString(
  String source, {
  required String name,
  required String value,
}) {
  final match = _entry(name).firstMatch(source);
  if (match == null || match[2] == value) return null;
  return source.replaceRange(
    match.start,
    match.end,
    '${match[1]}$value${match[3]}',
  );
}

RegExp _entry(String name) =>
    RegExp('(<key>${RegExp.escape(name)}</key>\\s*<string>)([^<]*)(</string>)');
