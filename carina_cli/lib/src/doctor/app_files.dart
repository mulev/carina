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
Set<String> declaredDependencies(YamlMap? pubspec) {
  final dependencies = pubspec?['dependencies'];
  return dependencies is YamlMap
      ? dependencies.keys.map((key) => key.toString()).toSet()
      : const {};
}

/// Whether any Dart file under the app's `lib/` contains [text].
///
/// Read as text rather than parsed: the doctor runs before `pub get` has
/// necessarily succeeded, and an import the app cannot resolve yet is exactly
/// the case worth reporting.
bool libMentions(TargetApp app, String text) {
  final lib = Directory(app.libDir);
  if (!lib.existsSync()) return false;
  return lib
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .any((file) => file.readAsStringSync().contains(text));
}
