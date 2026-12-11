import 'dart:io';

import 'package:yaml/yaml.dart';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';

/// The per-app half of the locale review: the prose that differs between one
/// app and the next.
///
/// It is a file of its own rather than a block in `carina.yaml` because
/// `flutter gen-l10n` rejects unknown keys in `l10n.yaml`, and because none of
/// it ever reaches `lib/carina.g.dart`.
class L10nConfig {
  /// Declares a configuration. Every field has the default an app that ships
  /// no `carina_l10n.yaml` gets.
  const L10nConfig({
    this.product = "this app's UI strings",
    this.register = 'consumer app',
    this.keepUntranslated = const [],
    this.genericityRule,
    this.example,
    this.nextStep = 'regenerate localizations and re-run flutter test',
    this.lprojSeed,
  });

  /// Reads [app]'s `carina_l10n.yaml`, or returns the defaults when it has
  /// none.
  factory L10nConfig.load(TargetApp app) {
    final file = File(app.carinaL10nYaml);
    if (!file.existsSync()) return const L10nConfig();
    return L10nConfig.parse(file.readAsStringSync(), path: app.carinaL10nYaml);
  }

  /// Parses the [source] read from [path].
  ///
  /// Every block and every key in it is optional; what is absent takes its
  /// default. A key the schema does not declare is an error rather than a
  /// silent default, so `next-step` fails the parse instead of reading as
  /// `next_step`.
  factory L10nConfig.parse(String source, {required String path}) {
    final doc = loadYaml(source);
    if (doc is! YamlMap) {
      throw CarinaSchemaError(
        'carina_l10n.yaml',
        'is not a YAML map',
        path: path,
      );
    }
    _rejectUnknown(doc, const {'review', 'ios'}, '', path);
    final review = _map(doc['review'], 'review', path);
    final ios = _map(doc['ios'], 'ios', path);
    _rejectUnknown(
      review,
      const {
        'product',
        'register',
        'keep_untranslated',
        'genericity_rule',
        'example',
        'next_step',
      },
      'review.',
      path,
    );
    _rejectUnknown(ios, const {'lproj_seed'}, 'ios.', path);
    const defaults = L10nConfig();
    return L10nConfig(
      product:
          _string(review['product'], 'review.product', path) ??
          defaults.product,
      register:
          _string(review['register'], 'review.register', path) ??
          defaults.register,
      keepUntranslated:
          _stringList(
            review['keep_untranslated'],
            'review.keep_untranslated',
            path,
          ) ??
          defaults.keepUntranslated,
      genericityRule: _string(
        review['genericity_rule'],
        'review.genericity_rule',
        path,
      ),
      example: _string(review['example'], 'review.example', path),
      nextStep:
          _string(review['next_step'], 'review.next_step', path) ??
          defaults.nextStep,
      lprojSeed: _string(ios['lproj_seed'], 'ios.lproj_seed', path),
    );
  }

  /// The noun phrase naming what is being reviewed.
  final String product;

  /// The register the translation is judged against.
  final String register;

  /// Tokens that stay in English in every locale.
  final List<String> keepUntranslated;

  /// An extra rule about staying product-neutral, for a framework rather than
  /// an app. Null leaves the bullet out of the prompt.
  final String? genericityRule;

  /// A worked example, verbatim. Null leaves the whole `<example>` block out.
  final String? example;

  /// What the operator does after a merge.
  final String nextStep;

  /// The seed the iOS `.lproj` UUIDs derive from. Null means the app has not
  /// declared one, and `carina l10n ios` requires `--seed`.
  final String? lprojSeed;
}

void _rejectUnknown(
  YamlMap map,
  Set<String> known,
  String prefix,
  String path,
) {
  for (final key in map.keys) {
    if (!known.contains(key.toString())) {
      throw CarinaSchemaError(
        '$prefix$key',
        'is not a key this schema declares; it knows '
            '${known.map((k) => '$prefix$k').join(', ')}',
        path: path,
      );
    }
  }
}

YamlMap _map(Object? node, String key, String path) {
  if (node == null) return YamlMap();
  if (node is! YamlMap) {
    throw CarinaSchemaError(key, 'must be a mapping', path: path);
  }
  return node;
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
  if (value is! YamlList) {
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
