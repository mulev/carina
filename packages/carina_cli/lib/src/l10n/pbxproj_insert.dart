/// A `project.pbxproj` that the provisioning steps cannot find their way
/// around.
///
/// The message is the one `add_ios_lproj.py` raised as `SystemExit`, so a
/// failure reads the same as it did before the port.
class PbxprojFailure implements Exception {
  /// Fails with [message].
  const PbxprojFailure(this.message);

  /// What went wrong, in the Python's exact words.
  final String message;

  @override
  String toString() => message;
}

final _unsafeTokenChar = RegExp(r'[^A-Za-z0-9_./]');
final _leadingIndent = RegExp(r'^[ \t]*');

/// A `children = ( … );` list, split into contiguous header, body and close.
final childrenBlock = RegExp(
  r'(?<header>\t\t\tchildren = \(\n)(?<body>.*?)(?<close>\t\t\t\);\n)',
  dotAll: true,
);

/// Quotes [value] when it holds a character Xcode would not leave bare.
///
/// `de` and `pt_BR` stay bare — the underscore is in the safe class — while
/// `pt-BR` and `zh-Hans` come back quoted.
String pbxToken(String value) =>
    _unsafeTokenChar.hasMatch(value) ? '"$value"' : value;

/// Reads the locale out of one `knownRegions` entry line.
String knownRegionValue(String line) {
  var value = line.trim();
  while (value.endsWith(',')) {
    value = value.substring(0, value.length - 1);
  }
  while (value.startsWith('"')) {
    value = value.substring(1);
  }
  while (value.endsWith('"')) {
    value = value.substring(0, value.length - 1);
  }
  return value;
}

/// The indent of [body]'s first non-blank line, or [fallback] when it has
/// none.
String entryIndent(String body, String fallback) {
  for (final line in body.split('\n')) {
    if (line.trim().isNotEmpty) return _leadingIndent.firstMatch(line)![0]!;
  }
  return fallback;
}

/// Whether [pbxproj] already references [path], quoted or bare.
bool hasPbxPath(String pbxproj, String path) =>
    pbxproj.contains('path = $path;') || pbxproj.contains('path = "$path";');

/// The id of the `PBXFileReference` whose path is [path], or null when the
/// project has none.
///
/// Xcode's own "Localize…" mints an id no seed reproduces, so the id a locale
/// has on disk is a question only the project can answer.
String? pbxFileRefUuid(String pbxproj, String path) {
  final quoted = RegExp.escape(path);
  final entry = RegExp(
    '^\t*([0-9A-F]{24}) /\\* [^\n]*? \\*/ = \\{isa = PBXFileReference;'
    '[^\n]*?path = (?:$quoted|"$quoted");',
    multiLine: true,
  );
  return entry.firstMatch(pbxproj)?.group(1);
}

/// Splices [lines] in just before [section]'s end marker.
///
/// Nothing to insert returns [pbxproj] untouched, which is why a project
/// missing the marker only fails when there was something to write.
String insertBeforeSectionEnd(
  String pbxproj,
  String section,
  List<String> lines,
) {
  if (lines.isEmpty) return pbxproj;
  final marker = '/* End $section section */';
  final index = pbxproj.indexOf(marker);
  if (index == -1) {
    throw PbxprojFailure('$section section not found in project.pbxproj');
  }
  return pbxproj.substring(0, index) + lines.join() + pbxproj.substring(index);
}

/// Where [match]'s `close` group starts.
///
/// Dart's [Match] carries no per-group offset, so this adds the lengths of the
/// groups before it. Correct only for a pattern whose groups are contiguous —
/// `header + body + close` with nothing between them, which is how all three
/// block patterns in `lproj_wiring.dart` are written.
int closeStart(RegExpMatch match) =>
    match.start +
    match.namedGroup('header')!.length +
    match.namedGroup('body')!.length;
