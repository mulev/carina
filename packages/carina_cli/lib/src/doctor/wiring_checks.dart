import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:yaml/yaml.dart';

import '../schema/carina_yaml.dart';
import 'app_files.dart';
import 'doctor_finding.dart';
import 'target_app.dart';

/// Reports subsystems, delegates and generated files the app has not wired.
List<DoctorFinding> checkWiring(CarinaYaml yaml, TargetApp app) {
  final pubspec = pubspecOf(app);
  return [
    ...generatedConfigFindings(app),
    if (pubspec != null && yaml.subsystems.contains('l10n'))
      ..._localizationFindings(app, pubspec),
    if (pubspec != null) ..._projectedBlockFindings(yaml, pubspec),
  ];
}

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
/// authoritative rather than aspirational. Also gates `carina check static`.
List<DoctorFinding> generatedConfigFindings(TargetApp app) {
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

/// With `l10n` on, the app's own gen-l10n output must resolve.
///
/// The two packages below are the only facet-conditional dependencies the
/// doctor still checks, and neither is a carina seam: `flutter gen-l10n`
/// writes `lib/l10n/app_localizations.dart` with an import of each, so a
/// pubspec that names neither fails to analyse whatever carina does. Every
/// other package a facet might use is the app's own choice — see
/// `docs/04-development/cli.md`.
List<DoctorFinding> _localizationFindings(TargetApp app, YamlMap pubspec) {
  final flutter = pubspec['flutter'];
  final generates = flutter is YamlMap && flutter['generate'] == true;
  final declared = declaredDependencies(pubspec);
  // Only the case `checkDeclaredImports` cannot see. Once gen-l10n has run,
  // `lib/l10n/app_localizations.dart` imports both packages and that check
  // reports an undeclared one with the same fix line; reporting it here too
  // would print the finding twice. Before gen-l10n has run there is no such
  // file, and this is the only check that catches the missing declaration.
  final imported = libImportedPackages(app);
  return [
    if (!declared.contains('flutter_localizations') &&
        !imported.contains('flutter_localizations'))
      const DoctorFinding.error(
        'The l10n subsystem is enabled but flutter_localizations is not a '
        'dependency',
        detail:
            'pubspec.yaml declares no flutter_localizations, which the '
            'generated AppLocalizations imports',
        fix:
            'add flutter_localizations with sdk: flutter under dependencies: '
            'in pubspec.yaml',
      ),
    if (!declared.contains('intl') && !imported.contains('intl'))
      const DoctorFinding.error(
        'The l10n subsystem is enabled but intl is not a dependency',
        detail:
            'pubspec.yaml declares no intl, which the generated '
            'AppLocalizations imports',
        fix: 'flutter pub add intl',
      ),
    if (!_delegates.any((symbol) => libMentions(app, symbol)))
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
