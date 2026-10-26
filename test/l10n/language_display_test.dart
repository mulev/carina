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

  group('localizedLanguageName', () {
    Future<String> resolve(
      WidgetTester tester,
      Widget Function(Widget) wrap,
      String code,
    ) async {
      late String result;
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) {
              result = localizedLanguageName(context, code);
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

    testWidgets('returns the localized name when the delegate is registered', (
      tester,
    ) async {
      expect(await resolve(tester, wrapLocalized, 'nl'), 'Dutch');
    });

    testWidgets('falls back to the raw code when no delegate is registered', (
      tester,
    ) async {
      expect(await resolve(tester, wrapPlain, 'nl'), 'nl');
    });

    testWidgets('never mislabels an unknown code', (tester) async {
      final name = await resolve(tester, wrapLocalized, 'zz');
      expect(name, isNot('English'));
      expect(name, 'zz');
    });
  });
}
