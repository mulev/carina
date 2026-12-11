import 'package:carina_cli/src/l10n/l10n_config.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

L10nConfig _parse(String source) =>
    L10nConfig.parse(source, path: '/app/carina_l10n.yaml');

Matcher _rejects(String key) =>
    throwsA(isA<CarinaSchemaError>().having((e) => e.key, 'key', key));

void main() {
  group('L10nConfig', () {
    test('reads all six review fields and the seed', () {
      final config = L10nConfig.load(copyAppTree());

      expect(config.product, "Fablum's UI strings");
      expect(config.register, 'reader app');
      expect(config.keepUntranslated, hasLength(11));
      expect(config.keepUntranslated.first, 'Fablum');
      expect(config.example, contains('homeWelcomeTitle'));
      expect(
        config.nextStep,
        'regenerate AppLocalizations (VS Code does this on save) and re-run '
        'flutter test',
      );
      expect(config.lprojSeed, 'fablum-lproj-2026');
      expect(config.genericityRule, isNull);
    });

    test('an app with no carina_l10n.yaml gets the defaults', () {
      final config = L10nConfig.load(copySampleApp());

      expect(config.product, "this app's UI strings");
      expect(config.register, 'consumer app');
      expect(config.keepUntranslated, isEmpty);
      expect(config.genericityRule, isNull);
      expect(config.example, isNull);
      expect(
        config.nextStep,
        'regenerate localizations and re-run flutter test',
      );
      expect(config.lprojSeed, isNull);
    });

    test('a block the file omits takes its defaults', () {
      final config = _parse('ios:\n  lproj_seed: x\n');

      expect(config.product, "this app's UI strings");
      expect(
        config.nextStep,
        'regenerate localizations and re-run flutter test',
      );
      expect(config.lprojSeed, 'x');
    });

    test('a key the schema does not declare is rejected', () {
      expect(
        () => _parse('review:\n  next-step: x\n'),
        _rejects('review.next-step'),
      );
    });

    test('a top-level key the schema does not declare is rejected', () {
      expect(() => _parse('prompt:\n  a: b\n'), _rejects('prompt'));
    });

    test('a non-string review field is rejected', () {
      expect(
        () => _parse('review:\n  product: 3\n'),
        _rejects('review.product'),
      );
    });

    test('keep_untranslated must be a list of strings', () {
      expect(
        () => _parse('review:\n  keep_untranslated: Fablum\n'),
        _rejects('review.keep_untranslated'),
      );
      expect(
        () => _parse('review:\n  keep_untranslated:\n    - 3\n'),
        _rejects('review.keep_untranslated'),
      );
    });

    test('a file that is not a map is rejected', () {
      expect(() => _parse('- a\n'), _rejects('carina_l10n.yaml'));
    });
  });
}
