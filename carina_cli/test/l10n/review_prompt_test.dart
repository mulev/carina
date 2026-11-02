import 'dart:io';

import 'package:carina_cli/src/l10n/arb_layout.dart';
import 'package:carina_cli/src/l10n/l10n_config.dart';
import 'package:carina_cli/src/l10n/l10n_error.dart';
import 'package:carina_cli/src/l10n/review_prompt.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'l10n_app.dart';

const _outputPath = '/app/l10n_reviews/de.json';

/// The brief the Python printed, minus the newline `print` appended.
///
/// The golden is a text file, so it carries that trailing newline; the
/// renderer hands back the brief itself, which `print` then terminates.
String _golden(String name) {
  final text = File(
    p.join('test', 'fixtures', 'l10n_goldens', name),
  ).readAsStringSync();
  return text.substring(0, text.length - 1);
}

/// The untranslated-token bullet [config] renders into the brief.
String _tokenBullet(L10nConfig config) =>
    '- Keep these tokens untranslated everywhere they appear: '
    '${config.keepUntranslated.join(', ')}.';

String _render(String? carinaL10nYaml) {
  final app = writeL10nApp(carinaL10nYaml: carinaL10nYaml);
  return buildReviewPrompt(
    layout: ArbLayout.of(app),
    config: L10nConfig.load(app),
    locale: 'de',
    outputPath: _outputPath,
  );
}

void main() {
  group('buildReviewPrompt', () {
    test('renders an app config byte-for-byte', () {
      expect(_render(null), _golden('prompt_app_de.txt'));
    });

    test("renders carina's own config byte-for-byte", () {
      expect(_render(carinaReviewConfig), _golden('prompt_carina_de.txt'));
    });

    test('the config is the only difference between the two renders', () {
      final appConfig = L10nConfig.parse(appReviewConfig, path: 'app');
      final carinaConfig = L10nConfig.parse(carinaReviewConfig, path: 'carina');
      final transformed = _golden('prompt_carina_de.txt')
          .replaceFirst('- ${carinaConfig.genericityRule}\n', '')
          .replaceAll(carinaConfig.product, appConfig.product)
          .replaceAll(
            'for a ${carinaConfig.register}',
            'for a ${appConfig.register}',
          )
          .replaceAll(_tokenBullet(carinaConfig), _tokenBullet(appConfig))
          .replaceAll(
            carinaConfig.example!.trimRight(),
            appConfig.example!.trimRight(),
          );
      expect(transformed, _golden('prompt_app_de.txt'));
    });

    test("the descriptions come from the template ARB, not the locale's", () {
      final rendered = _render(null);
      expect(rendered, contains('Shown while a page is loading'));
      expect(rendered, isNot(contains('NEVER RENDERED')));
    });

    test('@@locale and placeholder metadata reach neither payload block', () {
      final rendered = _render(null);
      expect(rendered, isNot(contains('@@locale')));
      expect(rendered, isNot(contains('"placeholders"')));
      expect(rendered, isNot(contains('"type": "String"')));
    });

    test('a missing ARB is refused before the language lookup', () {
      final app = writeL10nApp();
      final layout = ArbLayout.of(app);
      String run() => buildReviewPrompt(
        layout: layout,
        config: L10nConfig.load(app),
        locale: 'xx',
        outputPath: _outputPath,
      );
      expect(
        run,
        throwsA(
          isA<L10nError>().having(
            (error) => error.message,
            'message',
            'ERROR: ${layout.arbFor('xx')} not found',
          ),
        ),
      );
      writeAppFile(layout.arbFor('xx'), '');
      expect(
        run,
        throwsA(
          isA<L10nError>().having(
            (error) => error.message,
            'message',
            "ERROR: no language name for 'xx' in LANGUAGE_NAMES",
          ),
        ),
      );
    });

    test('an unnamed locale is refused', () {
      final app = writeL10nApp();
      final layout = ArbLayout.of(app);
      writeAppFile(layout.arbFor('tlh'), deArb);
      expect(
        () => buildReviewPrompt(
          layout: layout,
          config: L10nConfig.load(app),
          locale: 'tlh',
          outputPath: _outputPath,
        ),
        throwsA(
          isA<L10nError>().having(
            (error) => error.message,
            'message',
            "ERROR: no language name for 'tlh' in LANGUAGE_NAMES",
          ),
        ),
      );
    });
  });
}
