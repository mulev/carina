import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:yaml/yaml.dart';

import '../schema/carina_yaml.dart';
import 'doctor_finding.dart';
import 'target_app.dart';

/// Reports subsystems, delegates and generated files the app has not wired.
List<DoctorFinding> checkWiring(CarinaYaml yaml, TargetApp app) {
  final pubspec = _pubspec(app);
  return [
    ..._generatedConfigFindings(app),
    if (pubspec != null) ..._dependencyFindings(yaml, pubspec),
    if (pubspec != null && yaml.subsystems.contains('l10n'))
      ..._localizationFindings(app, pubspec),
    if (pubspec != null) ..._projectedBlockFindings(yaml, pubspec),
  ];
}

/// What each facet needs in the consuming app's `dependencies:`. Every entry
/// is a package both donor apps already declare; a facet that needs nothing
/// beyond `carina` itself carries no row.
const _subsystemDependencies = <String, List<String>>{
  'items': ['sqflite', 'path'],
  'images': ['image'],
  'services': [
    'http',
    'connectivity_plus',
    'internet_connection_checker_plus',
    'url_launcher',
  ],
  'observability': [
    'firebase_core',
    'firebase_crashlytics',
    'firebase_performance',
  ],
  'l10n': ['flutter_localizations', 'intl', 'flutter_localized_locales'],
  'debug': ['sensors_plus'],
  'acquisition': ['file_picker', 'path_provider', 'permission_handler'],
  'monetization': ['in_app_purchase'],
  'catalog': ['http', 'xml'],
  'opds': ['http', 'xml'],
};

/// The symbols an app may hand `localizationsDelegates`, or carina's own
/// strings render in English in every locale, silently.
///
/// Two spellings, because both are correct and the apps carina ships use the
/// first: the bundle a `...spread` pulls in, and the single delegate an app
/// composing the list by hand names.
const _delegates = [
  'CarinaLocalizations.localizationsDelegates',
  'CarinaLocalizations.delegate',
];

final _digestLine = RegExp(r'^// Digest: sha256:([0-9a-f]+)$', multiLine: true);

/// The generated config must exist and must carry the digest of the
/// `carina.yaml` that is on disk now — which is what makes the file
/// authoritative rather than aspirational.
List<DoctorFinding> _generatedConfigFindings(TargetApp app) {
  final generated = File(app.generatedConfig);
  if (!generated.existsSync()) {
    return [
      const DoctorFinding.error(
        'The app has no generated config',
        detail: 'missing lib/carina.g.dart',
        fix: 'carina generate',
      ),
    ];
  }

  final digest = sha256
      .convert(utf8.encode(File(app.carinaYaml).readAsStringSync()))
      .toString();
  final carried = _digestLine
      .firstMatch(generated.readAsStringSync())
      ?.group(1);
  if (carried == digest) return const [];

  return [
    DoctorFinding.error(
      'The generated config is stale',
      detail:
          'carina.yaml  sha256:$digest\n'
          'lib/carina.g.dart  ${carried == null ? '(no digest)' : 'sha256:$carried'}',
      fix: 'carina generate',
    ),
  ];
}

List<DoctorFinding> _dependencyFindings(CarinaYaml yaml, YamlMap pubspec) {
  final dependencies = pubspec['dependencies'];
  final declared = dependencies is YamlMap
      ? dependencies.keys.map((key) => key.toString()).toSet()
      : const <String>{};
  return [
    for (final subsystem in yaml.subsystems)
      for (final package in _subsystemDependencies[subsystem] ?? const [])
        if (!declared.contains(package))
          DoctorFinding.error(
            'Subsystem "$subsystem" is enabled but $package is not a '
            'dependency',
            detail: 'pubspec.yaml declares no $package',
            fix: 'flutter pub add $package',
          ),
  ];
}

List<DoctorFinding> _localizationFindings(TargetApp app, YamlMap pubspec) {
  final flutter = pubspec['flutter'];
  final generates = flutter is YamlMap && flutter['generate'] == true;
  return [
    if (!_delegates.any((symbol) => _libContains(app, symbol)))
      DoctorFinding.error(
        'No widget hands Localizations carina\'s delegates',
        detail: 'nothing under lib/ names ${_delegates.join(' or ')}',
        fix: "spread ${_delegates.first} into the app's localizationsDelegates",
      ),
    if (!generates)
      const DoctorFinding.error(
        'The app does not run gen-l10n',
        detail: 'pubspec.yaml does not set flutter: generate: true',
        fix: 'set generate: true under the flutter: key in pubspec.yaml',
      ),
  ];
}

/// `carina sync` projects `carina.yaml`'s `icons:` and `splash:` into the
/// pubspec, so a block that matches what sync writes is sync's own output and
/// nothing to report — warning about it told developers to delete what the
/// tool had just written. A block that disagrees is the copy the next sync
/// overwrites, which is the drift worth naming.
///
/// A block `carina.yaml` does not declare is silent: sync leaves it alone, so
/// carina does not own it and has no opinion about it.
List<DoctorFinding> _projectedBlockFindings(CarinaYaml yaml, YamlMap pubspec) =>
    [
      for (final (block, declared) in [
        ('flutter_launcher_icons', yaml.icons),
        ('flutter_native_splash', yaml.splash),
      ])
        if (declared.isNotEmpty &&
            pubspec.containsKey(block) &&
            !_sameValue(pubspec[block], declared))
          DoctorFinding.warning(
            "pubspec.yaml's $block block disagrees with carina.yaml",
            detail:
                'carina.yaml owns this block; pubspec.yaml carries another '
                'copy of it.',
            fix: 'carina sync',
          ),
    ];

/// Whether a `package:yaml` node holds what `carina.yaml` declared.
///
/// `==` cannot answer it: a YamlMap is equal only to itself, so the two sides
/// are walked.
bool _sameValue(Object? found, Object? declared) {
  if (found is Map && declared is Map) {
    return found.length == declared.length &&
        declared.entries.every(
          (entry) =>
              found.containsKey(entry.key) &&
              _sameValue(found[entry.key], entry.value),
        );
  }
  if (found is List && declared is List) {
    return found.length == declared.length &&
        declared.indexed.every((e) => _sameValue(found[e.$1], e.$2));
  }
  return found == declared;
}

bool _libContains(TargetApp app, String symbol) {
  final lib = Directory(app.libDir);
  if (!lib.existsSync()) return false;
  return lib
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .any((file) => file.readAsStringSync().contains(symbol));
}

YamlMap? _pubspec(TargetApp app) {
  final file = File(app.pubspec);
  if (!file.existsSync()) return null;
  final document = loadYaml(file.readAsStringSync());
  return document is YamlMap ? document : null;
}
