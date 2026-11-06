import 'carina_yaml.dart';
import 'yaml_readers.dart';

/// The optional `tests:` block of `carina.yaml` — what `carina test` needs to
/// know that differs between one app and the next.
///
/// Every key is optional and so is the block. An app that declares none runs
/// on the defaults below, which are the values a flavorless app's scripts
/// hard-code today (`komiro/scripts/run_native_unit_tests.sh:362`,
/// `komiro/scripts/run_integration_tests.sh:376`).
class CarinaTestsConfig {
  /// Declares a configuration. Every field carries the default an app that
  /// ships no `tests:` block gets.
  const CarinaTestsConfig({
    this.flavor,
    this.gradleUnitTask = ':app:testDebugUnitTest',
    this.integrationEntrypoint = 'integration_test/all_tests.dart',
    this.deviceOnly = const [],
    this.excludeTags = const [],
    this.noise,
  });

  /// Reads the `tests:` block out of the already-plain `carina.yaml` [doc].
  ///
  /// An absent key reads as the defaults, the way an absent `scripts:` reads
  /// as the empty set. Throws [CarinaSchemaError] naming the key and [path]
  /// for a key outside [knownKeys], a value of the wrong type, or a `noise`
  /// pattern Dart's regular-expression engine rejects.
  factory CarinaTestsConfig.read(Map<String, Object?> doc, String path) {
    if (!doc.containsKey('tests')) return const CarinaTestsConfig();
    final block = yamlMap(doc['tests'], 'tests', path);
    final unknown = block.keys.toSet().difference(knownKeys);
    if (unknown.isNotEmpty) {
      throw CarinaSchemaError(
        'tests',
        'names ${unknown.join(', ')}; carina knows ${knownKeys.join(', ')}',
        path: path,
      );
    }
    const defaults = CarinaTestsConfig();
    return CarinaTestsConfig(
      flavor: _string(block['flavor'], 'tests.flavor', path),
      gradleUnitTask:
          _string(block['gradle_unit_task'], 'tests.gradle_unit_task', path) ??
          defaults.gradleUnitTask,
      integrationEntrypoint:
          _string(
            block['integration_entrypoint'],
            'tests.integration_entrypoint',
            path,
          ) ??
          defaults.integrationEntrypoint,
      deviceOnly:
          _stringList(block['device_only'], 'tests.device_only', path) ??
          defaults.deviceOnly,
      excludeTags:
          _stringList(block['exclude_tags'], 'tests.exclude_tags', path) ??
          defaults.excludeTags,
      noise: _noise(block['noise'], 'tests.noise', path),
    );
  }

  /// The keys this block declares. One outside the set is a schema error,
  /// which catches `exclude_tag` before a suite silently runs everything.
  static const knownKeys = <String>{
    'flavor',
    'gradle_unit_task',
    'integration_entrypoint',
    'device_only',
    'exclude_tags',
    'noise',
  };

  /// The product flavor the device-bound suites build. Null passes no
  /// `--flavor`, which is what an app with no product flavors needs.
  final String? flavor;

  /// The Gradle task the native unit suite runs, e.g.
  /// `:app:testProdDebugUnitTest` for an app whose flavors delete the
  /// flavorless one.
  final String gradleUnitTask;

  /// The entrypoint phase 1 of the integration suite runs in one process.
  final String integrationEntrypoint;

  /// The integration test files that need `flutter drive` rather than
  /// `flutter test`, because they drive native gestures or hardware.
  final List<String> deviceOnly;

  /// The tags `carina test unit` drops from the run.
  final List<String> excludeTags;

  /// The terminal-only filter: a line it matches is kept out of the live view
  /// and still written to the run log. Null filters nothing.
  final RegExp? noise;
}

String? _string(Object? value, String key, String path) {
  if (value == null) return null;
  if (value is! String) {
    throw CarinaSchemaError(key, 'must be a string', path: path);
  }
  return value;
}

List<String>? _stringList(Object? value, String key, String path) {
  if (value == null) return null;
  if (value is! List) {
    throw CarinaSchemaError(key, 'must be a list of strings', path: path);
  }
  return [
    for (final entry in value)
      if (entry is String)
        entry
      else
        throw CarinaSchemaError(
          key,
          'holds "$entry", which is not a string',
          path: path,
        ),
  ];
}

RegExp? _noise(Object? value, String key, String path) {
  final pattern = _string(value, key, path);
  if (pattern == null) return null;
  try {
    return RegExp(pattern);
  } on FormatException catch (error) {
    throw CarinaSchemaError(
      key,
      'is not a regular expression: ${error.message}',
      path: path,
    );
  }
}
