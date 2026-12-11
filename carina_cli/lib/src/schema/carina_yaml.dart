import 'package:yaml/yaml.dart';

import 'run_config.dart';
import 'shots_config.dart';
import 'tests_config.dart';
import 'yaml_readers.dart';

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
    required this.tests,
    required this.run,
    required this.shots,
    required this.icons,
    required this.splash,
    required this.subsystems,
  });

  /// Reads and validates [source].
  ///
  /// Throws [CarinaSchemaError] naming the offending key and [path].
  factory CarinaYaml.parse(String source, {required String path}) {
    final doc = yamlMap(loadYaml(source), 'carina.yaml', path);
    final app = yamlMap(doc['app'], 'app', path);

    final name = appString(app, 'name', path, _packageName);
    final channelPrefix = appString(app, 'channel_prefix', path);
    if (channelPrefix.endsWith('/')) {
      throw CarinaSchemaError(
        'app.channel_prefix',
        'must not end in a slash — carina appends the channel name',
        path: path,
      );
    }
    final organization = appString(app, 'organization', path);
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
        description: appString(app, 'description', path),
        version: appString(app, 'version', path, _version),
        displayName: appString(app, 'display_name', path),
        displayNames: displayNames(app, path),
        bundleId: appString(app, 'bundle_id', path, _reverseDns),
        applicationId: appString(app, 'application_id', path, _reverseDns),
        channelPrefix: channelPrefix,
        userAgent: appString(app, 'user_agent', path),
        supportEmail: appString(app, 'support_email', path),
        homepage: appString(app, 'homepage', path),
        organization: organization,
        previousNames: previousNames(app, path, name),
      ),
      platforms: declaredList(doc, 'platforms', knownPlatforms, path),
      scripts: doc.containsKey('scripts')
          ? declaredList(doc, 'scripts', knownScripts, path)
          : const <String>{},
      tests: CarinaTestsConfig.read(doc, path),
      run: CarinaRunConfig.read(doc, path),
      shots: CarinaShotsConfig.read(doc, path),
      icons: yamlMap(doc['icons'], 'icons', path),
      splash: yamlMap(doc['splash'], 'splash', path),
      subsystems: declaredSubsystems(doc, path),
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
  /// `runners` is `validate` and the build-number script; `native` is the
  /// Kotlin and XCTest scaffolding. A name outside this set is a schema error,
  /// which catches a typo before `carina sync` would silently write nothing —
  /// and catches an app still declaring the retired `integration` facet, whose
  /// scripts `carina test integration` replaced.
  static const knownScripts = <String>{'runners', 'native'};

  /// Who this app is.
  final CarinaAppIdentity app;

  /// The native projects this app ships, from `platforms:`.
  final Set<String> platforms;

  /// The test-rig facets carina owns, from `scripts:`.
  ///
  /// Empty when the key is absent, which is how an app says carina owns none
  /// of its scripts — the opt-in default.
  final Set<String> scripts;

  /// What `carina test` needs to know about this app, from `tests:`.
  ///
  /// Carries the defaults when the key is absent, which is how an app that
  /// declares no block still runs every suite.
  final CarinaTestsConfig tests;

  /// What `carina run` launches with, from `run:`.
  ///
  /// Every value is null when the block is absent, which is the default an
  /// app that declares nothing gets.
  final CarinaRunConfig run;

  /// What `carina shots` photographs this app on, from `shots:`.
  ///
  /// Empty of profiles when the key is absent, which is how an app says it
  /// captures no store assets.
  final CarinaShotsConfig shots;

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
