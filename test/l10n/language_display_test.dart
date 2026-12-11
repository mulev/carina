import 'package:carina/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localized_locales/flutter_localized_locales.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('shortLanguageLabel', () {
    test('uppercases a simple language code', () {
      expect(shortLanguageLabel('en'), 'EN');
      expect(shortLanguageLabel('nl'), 'NL');
      expect(shortLanguageLabel('de'), 'DE');
    });

    test('takes the primary subtag from a region or script code', () {
      expect(shortLanguageLabel('pt-BR'), 'PT');
      expect(shortLanguageLabel('zh_Hans'), 'ZH');
    });
  });

  Future<String> resolve(
    WidgetTester tester,
    Widget Function(Widget) wrap,
    String Function(BuildContext, String) name,
    String code,
  ) async {
    late String result;
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) {
            result = name(context, code);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    return result;
  }

  Widget wrapLocalized(Widget child) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: <LocalizationsDelegate<dynamic>>[
      ...CarinaLocalizations.localizationsDelegates,
      LocaleNamesLocalizationsDelegate(),
    ],
    supportedLocales: CarinaLocalizations.supportedLocales,
    home: child,
  );

  Widget wrapPlain(Widget child) => MaterialApp(home: child);

  group('localizedLanguageName', () {
    testWidgets('returns the localized name when the delegate is registered', (
      tester,
    ) async {
      expect(
        await resolve(tester, wrapLocalized, localizedLanguageName, 'nl'),
        'Dutch',
      );
    });

    testWidgets('falls back to the raw code when no delegate is registered', (
      tester,
    ) async {
      expect(
        await resolve(tester, wrapPlain, localizedLanguageName, 'nl'),
        'nl',
      );
    });

    testWidgets('never mislabels an unknown code', (tester) async {
      final name = await resolve(
        tester,
        wrapLocalized,
        localizedLanguageName,
        'zz',
      );
      expect(name, isNot('English'));
      expect(name, 'zz');
    });
  });

  group('catalogLanguageName', () {
    testWidgets('returns the localized name when the delegate is registered', (
      tester,
    ) async {
      expect(
        await resolve(tester, wrapLocalized, catalogLanguageName, 'nl'),
        'Dutch',
      );
    });

    testWidgets('falls back to the name the catalog itself writes', (
      tester,
    ) async {
      expect(
        await resolve(tester, wrapPlain, catalogLanguageName, 'nl'),
        'Dutch',
      );
      expect(
        await resolve(tester, wrapPlain, catalogLanguageName, 'fr'),
        'French',
      );
    });

    testWidgets('returns a code no table knows as itself', (tester) async {
      expect(await resolve(tester, wrapPlain, catalogLanguageName, 'zz'), 'zz');
      expect(
        await resolve(tester, wrapLocalized, catalogLanguageName, 'zz'),
        'zz',
      );
    });
  });
}
