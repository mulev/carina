import 'package:carina/utils.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every locale an app ships must be able to build a `MaterialApp`.
///
/// `flutter_localizations` covers the 82 languages in
/// `kMaterialSupportedLanguages`; Luxembourgish and Maltese are outside that
/// set. Without a fallback delegate `MaterialApp` throws on first build, so
/// the app never opens in those languages — which is how fablum's Maltese and
/// Luxembourgish screenshot runs failed before the fix this file guards.
void main() {
  Widget appInLocale(Locale locale) => MaterialApp(
    locale: locale,
    localizationsDelegates: const <LocalizationsDelegate<Object>>[
      FallbackMaterialLocalizationsDelegate(),
      FallbackCupertinoLocalizationsDelegate(),
      GlobalMaterialLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    supportedLocales: const <Locale>[
      Locale('en'),
      Locale('de'),
      Locale('lb'),
      Locale('mt'),
    ],
    home: Builder(
      builder: (context) => Column(
        children: <Widget>[
          // Both probes must differ between the two fallback targets, or the
          // comparison below passes whatever the map says. okButtonLabel is
          // "OK" in German and English alike and proves nothing.
          Text(MaterialLocalizations.of(context).cancelButtonLabel),
          Text(CupertinoLocalizations.of(context).datePickerDateOrder.name),
        ],
      ),
    ),
  );

  testWidgets('lb borrows German widget strings, mt borrows British English', (
    tester,
  ) async {
    Future<(String?, String?)> probe(Locale locale) async {
      await tester.pumpWidget(appInLocale(locale));
      final texts = find.byType(Text);
      return (
        tester.widget<Text>(texts.at(0)).data,
        tester.widget<Text>(texts.at(1)).data,
      );
    }

    // lb is compared against a live de build: German is in supportedLocales,
    // so it resolves to itself.
    expect(await probe(const Locale('lb')), await probe(const Locale('de')));

    // mt cannot be compared the same way. en_GB is not in supportedLocales, so
    // pumping it resolves to en_US and would be the wrong reference — the
    // delegate loads en_GB directly, which is the whole point of the mapping.
    // Assert its values instead, with en_US beside them to show the date order
    // really differs.
    expect(await probe(const Locale('mt')), ('Cancel', 'dmy'));
    expect(await probe(const Locale('en')), ('Cancel', 'mdy'));
  });

  group('isSupported', () {
    // The donor proved this by looping fablum's 49 shipped locales. Carina
    // ships no locale list of its own until Phase 11, and hand-copying one
    // here would test the copy rather than the delegate, so the claim is made
    // at the delegate's own level: it answers for the two gaps and yields
    // everything else to GlobalMaterialLocalizations.
    const material = FallbackMaterialLocalizationsDelegate();
    const cupertino = FallbackCupertinoLocalizationsDelegate();

    test('both delegates claim the locales Flutter does not ship', () {
      expect(material.isSupported(const Locale('lb')), isTrue);
      expect(material.isSupported(const Locale('mt')), isTrue);
      expect(cupertino.isSupported(const Locale('lb')), isTrue);
      expect(cupertino.isSupported(const Locale('mt')), isTrue);
    });

    test('both delegates yield every locale Flutter does ship', () {
      for (final locale in const <Locale>[
        Locale('de'),
        Locale('en'),
        Locale('fr'),
      ]) {
        expect(material.isSupported(locale), isFalse);
        expect(cupertino.isSupported(locale), isFalse);
      }
    });

    test('a country code does not change the answer', () {
      expect(material.isSupported(const Locale('lb', 'LU')), isTrue);
      expect(material.isSupported(const Locale('en', 'GB')), isFalse);
    });

    test('neither delegate ever asks to reload', () {
      expect(material.shouldReload(material), isFalse);
      expect(cupertino.shouldReload(cupertino), isFalse);
    });
  });
}
