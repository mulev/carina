import 'package:carina/utils.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveLocale', () {
    const supported = <Locale>[Locale('de'), Locale('en'), Locale('fr')];

    test('no requested locale resolves to English', () {
      expect(resolveLocale(null, supported), const Locale('en'));
    });

    test('an exact language and country match wins over language alone', () {
      expect(
        resolveLocale(const Locale('pt', 'BR'), const <Locale>[
          Locale('pt'),
          Locale('pt', 'BR'),
        ]),
        const Locale('pt', 'BR'),
      );
    });

    test('an unsupported country falls back to the language', () {
      expect(
        resolveLocale(const Locale('de', 'AT'), supported),
        const Locale('de'),
      );
    });

    test('an unsupported language resolves to English', () {
      expect(resolveLocale(const Locale('ja'), supported), const Locale('en'));
    });

    test('the supported list order decides among equal candidates', () {
      expect(
        resolveLocale(const Locale('en', 'AU'), const <Locale>[
          Locale('en', 'GB'),
          Locale('en'),
        ]),
        const Locale('en', 'GB'),
      );
    });

    test('English is returned even when it is not supported', () {
      // The fallback is a constant, not a lookup: a caller that supports
      // neither the requested locale nor English still gets a locale back
      // rather than null, which is what keeps MaterialApp building.
      expect(
        resolveLocale(const Locale('ja'), const <Locale>[Locale('fr')]),
        const Locale('en'),
      );
    });
  });
}
