import 'yaml_readers.dart';

/// The optional `run:` block of `carina.yaml` — what `carina run` launches
/// with when no flag overrides it.
class CarinaRunConfig {
  /// Holds an already-validated block. Use [CarinaRunConfig.read].
  const CarinaRunConfig({this.flavor, this.dartDefineFile});

  /// Reads `run:` out of the already-plain `carina.yaml` [doc].
  ///
  /// An absent key is the empty config, not an error: an app that declares
  /// nothing still runs, which is how komiro — flavorless, with its defines
  /// in a file — is launched with no block at all. Throws
  /// `CarinaSchemaError` naming the key and [path] for a key outside
  /// [knownKeys] or a value of the wrong type.
  factory CarinaRunConfig.read(Map<String, Object?> doc, String path) {
    if (!doc.containsKey('run')) return const CarinaRunConfig();
    final block = yamlMap(doc['run'], 'run', path);
    rejectUnknownKeys(block, knownKeys, 'run', path);
    return CarinaRunConfig(
      flavor: optionalString(block['flavor'], 'run.flavor', path),
      dartDefineFile: optionalString(
        block['dart_define_file'],
        'run.dart_define_file',
        path,
      ),
    );
  }

  /// The keys `run:` accepts. Anything else is a schema error, which catches
  /// a typo before a launch silently takes a default — and keeps a per-run
  /// computed value like `DEBUG_LOG_DIR` out of a static file, where it would
  /// be wrong on every launch but the first.
  static const knownKeys = <String>{'flavor', 'dart_define_file'};

  /// The Flutter flavor every debug launch names — `prod` in fablum, absent
  /// in komiro, which declares none.
  final String? flavor;

  /// A JSON file of dart-defines, relative to the app root, handed to Flutter
  /// as `--dart-define-from-file`.
  ///
  /// Flutter's own flag, not a carina format: that is what lets an app keep
  /// its keys in the gitignored `dart_defines.*.json` it already has.
  final String? dartDefineFile;
}
