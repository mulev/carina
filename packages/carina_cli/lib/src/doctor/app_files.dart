/// Reads what a consuming app's own files say, for the checks that ask.
///
/// Every reader here is tolerant of a file that is missing or malformed: the
/// doctor runs on trees that are mid-migration, and a check that throws tells
/// the developer less than a check that reports nothing.
library;

import 'dart:io';

import 'package:yaml/yaml.dart';

import 'target_app.dart';

/// The app's `pubspec.yaml` as YAML, or `null` when it is absent or is not a
/// mapping.
YamlMap? pubspecOf(TargetApp app) {
  final file = File(app.pubspec);
  if (!file.existsSync()) return null;
  final document = loadYaml(file.readAsStringSync());
  return document is YamlMap ? document : null;
}

/// The package names [pubspec] declares under `dependencies:`.
Set<String> declaredDependencies(YamlMap? pubspec) =>
    _names(pubspec, 'dependencies');

/// The package names [pubspec] declares in any of its three dependency
/// blocks.
///
/// For checks that ask whether the app has a package at all rather than
/// whether it ships with it: a harness that takes an adapter as a
/// `dev_dependency`, or a checkout that pins one through
/// `dependency_overrides`, has declared it.
Set<String> declaredPackages(YamlMap? pubspec) => {
  for (final block in const [
    'dependencies',
    'dev_dependencies',
    'dependency_overrides',
  ])
    ..._names(pubspec, block),
};

Set<String> _names(YamlMap? pubspec, String block) {
  final declared = pubspec?[block];
  return declared is YamlMap
      ? declared.keys.map((key) => key.toString()).toSet()
      : const {};
}

/// Whether any Dart file under the app's `lib/` contains [text].
///
/// Read as text rather than parsed: the doctor runs before `pub get` has
/// necessarily succeeded, and an import the app cannot resolve yet is exactly
/// the case worth reporting.
bool libMentions(TargetApp app, String text) =>
    _libFiles(app).any((source) => source.contains(text));

/// Every package a Dart file under the app's `lib/` imports or exports.
///
/// Directives, not substrings: a package name turns up in commented-out
/// imports, in doc-comment examples and in log lines, and reporting an app
/// for code it does not compile is worse than reporting nothing. Block
/// comments are stripped first, because `^` anchors to a line start that a
/// `/* */` body has as readily as real code does.
///
/// A directive is read whole, to its `;`, and every `package:` URI in it
/// counts. A configuration URI names two — `import 'package:sqflite_common/…'
/// if (dart.library.io) 'package:sqflite/…';` is how an app writes the
/// platform choice carina's item store documents — and reading only the first
/// would miss the one the app actually ships. Taking the whole directive also
/// covers a URI on its own line and `import'package:…'` with no space.
Set<String> libImportedPackages(TargetApp app) => {
  for (final source in _libFiles(app))
    for (final directive in _directive.allMatches(
      source.replaceAll(_blockComment, ''),
    ))
      for (final uri in _packageUri.allMatches(directive.group(0)!))
        uri.group(1)!,
};

final _blockComment = RegExp(r'/\*.*?\*/', dotAll: true);
final _directive = RegExp(r'^[ \t]*(?:import|export)\b[^;]*;', multiLine: true);
final _packageUri = RegExp('''['"]package:([a-zA-Z0-9_]+)/''');

/// The package name [pubspec] declares, or null when it names none.
///
/// A file under `lib/` reaching another file by `package:<own name>/` is the
/// app importing itself, which no pubspec entry covers and no check should
/// report.
String? declaredName(YamlMap? pubspec) => pubspec?['name']?.toString();

Iterable<String> _libFiles(TargetApp app) {
  final lib = Directory(app.libDir);
  if (!lib.existsSync()) return const [];
  return lib
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .map((file) => file.readAsStringSync());
}
