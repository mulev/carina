import 'package:yaml/yaml.dart';

/// Raised when a config file this CLI parses — `carina.yaml`, `l10n.yaml`,
/// `carina_l10n.yaml` — is missing a key, or holds a value the schema does
/// not accept.
///
/// Carries the key and the file so the message a developer reads names the
/// line to edit rather than a type that failed to cast.
class CarinaSchemaError implements Exception {
  /// Reports that [key] in [path] did not meet [expectation].
  CarinaSchemaError(this.key, this.expectation, {required this.path});

  /// The offending key, in `section.key` form.
  final String key;

  /// What the schema expected of it.
  final String expectation;

  /// The file the key was read from.
  final String path;

  @override
  String toString() => '$path: $key $expectation';
}

/// The app identity half of `carina.yaml` — every value that is this app's
/// rather than carina's.
class CarinaAppIdentity {
  /// Declares an app's identity. Only [previousNames] is optional: an app that
  /// has never been renamed has none.
  const CarinaAppIdentity({
    required this.name,
    required this.description,
    required this.version,
    required this.displayName,
    required this.displayNames,
    required this.bundleId,
    required this.applicationId,
    required this.channelPrefix,
    required this.userAgent,
    required this.supportEmail,
    required this.homepage,
    required this.organization,
    this.previousNames = const [],
  });

  /// The pub package name, as `pubspec.yaml` declares it.
  final String name;

  /// The one-line store and pubspec description.
  final String description;

  /// `major.minor.patch`, with an optional `+build`.
  final String version;

  /// The name the launcher shows.
  final String displayName;

  /// Per-locale overrides of [displayName], keyed by BCP-47 tag.
  final Map<String, String> displayNames;

  /// iOS `PRODUCT_BUNDLE_IDENTIFIER` for the Runner target.
  final String bundleId;

  /// Android `applicationId` and `namespace`.
  final String applicationId;

  /// Platform-channel namespace, e.g. `dev.madbunnies.fablum`.
  final String channelPrefix;

  /// The `User-Agent` every outbound request is signed with.
  final String userAgent;

  /// Where a user's support mail goes.
  final String supportEmail;

  /// The product page.
  final String homepage;

  /// The publishing organisation, as it is spelled in a copyright line.
  final String organization;

  /// Names this app has shipped under, for the leftover scan.
  final List<String> previousNames;
}

/// A parsed, validated `carina.yaml`.
class CarinaYaml {
  /// Holds an already-validated document. Use [CarinaYaml.parse] to read one.
  const CarinaYaml({
    required this.app,
    required this.platforms,
    required this.scripts,
    required this.icons,
    required this.splash,
    required this.subsystems,
  });

  /// Reads and validates [source].
  ///
  /// Throws [CarinaSchemaError] naming the offending key and [path].
  factory CarinaYaml.parse(String source, {required String path}) {
    final doc = _map(loadYaml(source), 'carina.yaml', path);
    final app = _map(doc['app'], 'app', path);

    final name = _string(app, 'name', path, _packageName);
    final channelPrefix = _string(app, 'channel_prefix', path);
    if (channelPrefix.endsWith('/')) {
      throw CarinaSchemaError(
        'app.channel_prefix',
        'must not end in a slash — carina appends the channel name',
        path: path,
      );
    }
    final organization = _string(app, 'organization', path);
    if (organization == 'com.example') {
      throw CarinaSchemaError(
        'app.organization',
        'is still the flutter create placeholder com.example',
        path: path,
      );
    }

    return CarinaYaml(
      app: CarinaAppIdentity(
        name: name,
        description: _string(app, 'description', path),
        version: _string(app, 'version', path, _version),
        displayName: _string(app, 'display_name', path),
        displayNames: _displayNames(app, path),
        bundleId: _string(app, 'bundle_id', path, _reverseDns),
        applicationId: _string(app, 'application_id', path, _reverseDns),
        channelPrefix: channelPrefix,
        userAgent: _string(app, 'user_agent', path),
        supportEmail: _string(app, 'support_email', path),
        homepage: _string(app, 'homepage', path),
        organization: organization,
        previousNames: _previousNames(app, path, name),
      ),
      platforms: _declared(doc, 'platforms', knownPlatforms, path),
      scripts: doc.containsKey('scripts')
          ? _declared(doc, 'scripts', knownScripts, path)
          : const <String>{},
      icons: _map(doc['icons'], 'icons', path),
      splash: _map(doc['splash'], 'splash', path),
      subsystems: _subsystems(doc, path),
    );
  }

  /// The facet names carina ships. A `subsystems:` key outside this set is a
  /// schema error, which catches a typo before the doctor would pass it.
  static const knownSubsystems = <String>{
    'items',
    'images',
    'services',
    'observability',
    'l10n',
    'debug',
    'collection',
    'acquisition',
    'monetization',
    'catalog',
    'opds',
    'viewer',
    'guidance',
    'help',
  };

  /// The platforms a Flutter app can declare a native project for.
  static const knownPlatforms = <String>{
    'ios',
    'android',
    'macos',
    'windows',
    'linux',
    'web',
  };

  /// The test-rig facets carina owns in an app that declares them.
  ///
  /// `runners` is the script set and `validate`; `native` is the Kotlin and
  /// XCTest scaffolding; `integration` is the device-bound rig. A name outside
  /// this set is a schema error, which catches a typo before `carina sync`
  /// would silently write nothing.
  static const knownScripts = <String>{'runners', 'native', 'integration'};

  /// Who this app is.
  final CarinaAppIdentity app;

  /// The native projects this app ships, from `platforms:`.
  final Set<String> platforms;

  /// The test-rig facets carina owns, from `scripts:`.
  ///
  /// Empty when the key is absent, which is how an app says carina owns none
  /// of its scripts — the opt-in default.
  final Set<String> scripts;

  /// The `flutter_launcher_icons` block, verbatim.
  final Map<String, Object?> icons;

  /// The `flutter_native_splash` block, verbatim.
  final Map<String, Object?> splash;

  /// The carina facets this app initialises — the keys set to `true`.
  final Set<String> subsystems;
}

final _packageName = RegExp(r'^[a-z][a-z0-9_]*$');
final _reverseDns = RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$');
final _version = RegExp(r'^\d+\.\d+\.\d+(\+\d+)?$');
final _locale = RegExp(r'^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$');

/// Turns `package:yaml`'s nodes into plain Dart collections, so a caller never
/// has to know which library parsed the file.
Object? _plain(Object? node) => switch (node) {
  YamlMap() => {
    for (final entry in node.entries) entry.key.toString(): _plain(entry.value),
  },
  YamlList() => [for (final entry in node) _plain(entry)],
  _ => node,
};

Map<String, Object?> _map(Object? node, String key, String path) {
  final plain = _plain(node);
  if (plain is! Map<String, Object?>) {
    throw CarinaSchemaError(key, 'is missing, or is not a mapping', path: path);
  }
  return plain;
}

String _string(
  Map<String, Object?> app,
  String key,
  String path, [
  RegExp? pattern,
]) {
  final value = app[key];
  if (value is! String || value.isEmpty) {
    throw CarinaSchemaError(
      'app.$key',
      'must be a non-empty string',
      path: path,
    );
  }
  if (pattern != null && !pattern.hasMatch(value)) {
    throw CarinaSchemaError(
      'app.$key',
      'does not match ${pattern.pattern}: $value',
      path: path,
    );
  }
  return value;
}

Map<String, String> _displayNames(Map<String, Object?> app, String path) {
  final raw = _plain(app['display_names']) ?? const <String, Object?>{};
  if (raw is! Map<String, Object?>) {
    throw CarinaSchemaError(
      'app.display_names',
      'must be a mapping of BCP-47 tag to name',
      path: path,
    );
  }
  final names = <String, String>{};
  for (final entry in raw.entries) {
    final value = entry.value;
    if (!_locale.hasMatch(entry.key) || value is! String) {
      throw CarinaSchemaError(
        'app.display_names',
        'holds ${entry.key}, which is not a BCP-47 tag with a name',
        path: path,
      );
    }
    names[entry.key] = value;
  }
  return names;
}

List<String> _previousNames(
  Map<String, Object?> app,
  String path,
  String name,
) {
  final raw = _plain(app['previous_names']) ?? const <Object?>[];
  if (raw is! List) {
    throw CarinaSchemaError(
      'app.previous_names',
      'must be a list of names this app has shipped under',
      path: path,
    );
  }
  for (final entry in raw) {
    if (entry is! String || entry.isEmpty || entry == name) {
      throw CarinaSchemaError(
        'app.previous_names',
        'holds "$entry", which is empty or is the current name',
        path: path,
      );
    }
  }
  return raw.cast<String>();
}

Set<String> _declared(
  Map<String, Object?> doc,
  String key,
  Set<String> known,
  String path,
) {
  final raw = _plain(doc[key]);
  if (raw is! List) {
    throw CarinaSchemaError(key, 'must be a list', path: path);
  }
  final declared = {for (final entry in raw) entry.toString()};
  final unknown = declared.difference(known);
  if (unknown.isNotEmpty) {
    throw CarinaSchemaError(
      key,
      'names ${unknown.join(', ')}; carina knows ${known.join(', ')}',
      path: path,
    );
  }
  return declared;
}

Set<String> _subsystems(Map<String, Object?> doc, String path) {
  final declared = _map(doc['subsystems'], 'subsystems', path);
  final unknown = declared.keys.toSet().difference(CarinaYaml.knownSubsystems);
  if (unknown.isNotEmpty) {
    throw CarinaSchemaError(
      'subsystems',
      'names ${unknown.join(', ')}; carina ships '
          '${CarinaYaml.knownSubsystems.join(', ')}',
      path: path,
    );
  }
  return {
    for (final entry in declared.entries)
      if (entry.value == true) entry.key,
  };
}
