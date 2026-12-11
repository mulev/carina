import 'carina_yaml.dart';
import 'yaml_readers.dart';

/// One device profile an app captures its store assets on.
///
/// [platform] is `ios` or `android`; [match] is a case-insensitive substring
/// of the device row — name, id or target platform — which is how `android`
/// finds an emulator called `sdk gphone64 arm64`.
///
/// Declared here rather than in the shot contract: the contract says which
/// shots exist and which profile key each belongs to, and what hardware a key
/// runs on is the host's answer. An app that moves to other devices rewrites
/// this block and leaves its contract — the file the website mirrors —
/// untouched.
typedef ShotProfile = ({String platform, String match});

/// The optional `shots:` block of `carina.yaml` — what `carina shots` needs
/// to know about an app before it can photograph it.
class CarinaShotsConfig {
  /// Holds an already-validated block. Use [CarinaShotsConfig.read].
  const CarinaShotsConfig({
    this.profiles = const {},
    this.seedEntrypoint = 'integration_test/store_assets_seed_test.dart',
    this.fixtureDir = 'carina_shot_fixtures',
  });

  /// Reads `shots:` out of the already-plain `carina.yaml` [doc].
  ///
  /// An absent key is the empty config: an app that captures nothing declares
  /// no block, and `carina shots` says so rather than guessing a device.
  /// Throws [CarinaSchemaError] naming the key and [path] for a key outside
  /// [knownKeys], a value of the wrong type, or a profile missing either of
  /// its two fields.
  factory CarinaShotsConfig.read(Map<String, Object?> doc, String path) {
    if (!doc.containsKey('shots')) return const CarinaShotsConfig();
    final block = yamlMap(doc['shots'], 'shots', path);
    rejectUnknownKeys(block, knownKeys, 'shots', path);
    const defaults = CarinaShotsConfig();
    return CarinaShotsConfig(
      profiles: _profiles(block['profiles'], path),
      seedEntrypoint:
          optionalString(
            block['seed_entrypoint'],
            'shots.seed_entrypoint',
            path,
          ) ??
          defaults.seedEntrypoint,
      fixtureDir:
          optionalString(block['fixture_dir'], 'shots.fixture_dir', path) ??
          defaults.fixtureDir,
    );
  }

  /// The keys `shots:` accepts. Anything else is a schema error, which catches
  /// `profile:` before a capture resolves no device and reports an empty run.
  static const knownKeys = <String>{
    'profiles',
    'seed_entrypoint',
    'fixture_dir',
  };

  /// The device profiles this app captures on, in declaration order.
  ///
  /// Empty when the block declares none, which `carina shots` refuses: carina
  /// ships no device list, so an app that declares none has said nothing about
  /// what to capture on.
  final Map<String, ShotProfile> profiles;

  /// The app's own seed test, relative to the app root, which
  /// `carina shots --seed-test` runs instead of capturing.
  final String seedEntrypoint;

  /// The directory inside the installed app's documents directory that the
  /// contract and the fixtures are staged into.
  ///
  /// The app reads the same name back on the device — `carina_shots`'
  /// `shotFixtureRoot()` by default, or the app's own helper when it names
  /// its own directory here.
  final String fixtureDir;
}

Map<String, ShotProfile> _profiles(Object? node, String path) {
  if (node == null) return const {};
  final declared = yamlMap(node, 'shots.profiles', path);
  return {
    for (final entry in declared.entries)
      entry.key: _profile(
        yamlMap(entry.value, 'shots.profiles.${entry.key}', path),
        entry.key,
        path,
      ),
  };
}

ShotProfile _profile(Map<String, Object?> declared, String key, String path) =>
    (
      platform: _field(declared, key, 'platform', path),
      match: _field(declared, key, 'match', path),
    );

String _field(
  Map<String, Object?> profile,
  String key,
  String field,
  String path,
) {
  final value = optionalString(
    profile[field],
    'shots.profiles.$key.$field',
    path,
  );
  if (value == null) {
    throw CarinaSchemaError(
      'shots.profiles.$key.$field',
      'is required: a profile names the platform and the device it is '
          'captured on',
      path: path,
    );
  }
  return value;
}
