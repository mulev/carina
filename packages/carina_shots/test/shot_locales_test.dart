import 'package:carina_shots/carina_shots.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _supported = [
  Locale('en'),
  Locale('de'),
  Locale('pt', 'BR'),
  Locale('zh'),
  Locale('zh', 'TW'),
];

const _aliases = {'pt_BR': 'pt-br', 'zh_TW': 'zh-hant', 'zh': 'zh-hans'};

List<String> _codes(List<CaptureLocale> locales) =>
    locales.map((locale) => locale.code).toList();

void main() {
  test('all is every supported locale, once, in order', () {
    final resolved = resolveCaptureLocales(
      'all',
      supported: _supported,
      aliases: _aliases,
    );

    expect(_codes(resolved), ['en', 'de', 'pt-br', 'zh-hans', 'zh-hant']);
  });

  test('leaves every unaliased locale on its language code', () {
    final resolved = resolveCaptureLocales(
      'all',
      supported: const [Locale('en'), Locale('de'), Locale('fr')],
    );

    expect(_codes(resolved), ['en', 'de', 'fr']);
  });

  test('refuses two locales that would land in one directory', () {
    expect(
      () => resolveCaptureLocales('all', supported: _supported),
      throwsArgumentError,
    );
  });

  test('maps an aliased code back to its locale', () {
    final resolved = resolveCaptureLocales(
      'zh-hant',
      supported: _supported,
      aliases: _aliases,
    );

    expect(resolved.single.locale, const Locale('zh', 'TW'));
  });

  test('leaves a plain language code alone', () {
    final resolved = resolveCaptureLocales(
      'de',
      supported: _supported,
      aliases: _aliases,
    );

    expect(resolved.single, (code: 'de', locale: const Locale('de')));
  });

  test('keeps the order given and ignores surrounding whitespace', () {
    final resolved = resolveCaptureLocales(
      ' de , en ',
      supported: _supported,
      aliases: _aliases,
    );

    expect(_codes(resolved), ['de', 'en']);
  });

  test('rejects an unknown code', () {
    expect(
      () =>
          resolveCaptureLocales('xx', supported: _supported, aliases: _aliases),
      throwsArgumentError,
    );
  });

  test('rejects an underscore form when the alias declares a hyphen', () {
    expect(
      () => resolveCaptureLocales(
        'pt_BR',
        supported: _supported,
        aliases: _aliases,
      ),
      throwsArgumentError,
    );
  });

  test('rejects an empty spec', () {
    expect(
      () =>
          resolveCaptureLocales('  ', supported: _supported, aliases: _aliases),
      throwsArgumentError,
    );
  });

  test('rejects a code listed twice', () {
    expect(
      () => resolveCaptureLocales(
        'de,de',
        supported: _supported,
        aliases: _aliases,
      ),
      throwsArgumentError,
    );
  });

  test('rejects an empty supported list rather than capturing nothing', () {
    expect(
      () => resolveCaptureLocales('all', supported: const []),
      throwsArgumentError,
    );
  });
}
