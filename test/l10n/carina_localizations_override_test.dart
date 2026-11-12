import 'package:carina/l10n.dart';
import 'package:carina/l10n/carina_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _AppEn extends CarinaLocalizationsEn {
  @override
  String get commonGotIt => 'Understood';
}

CarinaLocalizations _englishOnly(Locale locale, CarinaLocalizations base) =>
    locale.languageCode == 'en' ? _AppEn() : base;

CarinaLocalizations _never(Locale locale, CarinaLocalizations base) => base;

Future<CarinaLocalizations> _readL10n(
  WidgetTester tester,
  Locale locale,
  CarinaLocalizations Function(Locale, CarinaLocalizations) wrap,
) async {
  late CarinaLocalizations l10n;
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: <LocalizationsDelegate<dynamic>>[
        CarinaLocalizationsOverride(wrap),
        ...CarinaLocalizations.localizationsDelegates,
      ],
      supportedLocales: CarinaLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          l10n = context.carinaL10n;
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  await tester.pump();
  return l10n;
}

void main() {
  testWidgets('the override supplies the string it replaces', (tester) async {
    final l10n = await _readL10n(tester, const Locale('en'), _englishOnly);

    expect(l10n.commonGotIt, 'Understood');
  });

  testWidgets('every other string still comes from carina', (tester) async {
    final l10n = await _readL10n(tester, const Locale('en'), _englishOnly);

    expect(l10n.commonRetry, 'Retry');
    expect(l10n.commonLoading, 'Loading...');
  });

  testWidgets('a locale the override passes through is unchanged', (
    tester,
  ) async {
    final l10n = await _readL10n(tester, const Locale('de'), _englishOnly);

    expect(l10n.commonGotIt, 'Verstanden');
  });

  testWidgets('an override that returns base changes nothing', (tester) async {
    final l10n = await _readL10n(tester, const Locale('en'), _never);

    expect(l10n.commonGotIt, 'Got it');
  });

  test('shouldReload follows the wrap function', () {
    const sameWrap = _englishOnly;

    expect(
      CarinaLocalizationsOverride(
        sameWrap,
      ).shouldReload(CarinaLocalizationsOverride(sameWrap)),
      isFalse,
    );
    expect(
      CarinaLocalizationsOverride(
        _never,
      ).shouldReload(CarinaLocalizationsOverride(_englishOnly)),
      isTrue,
    );
  });

  test('isSupported matches carina, locale for locale', () {
    final override = CarinaLocalizationsOverride(_never);

    expect(override.isSupported(const Locale('pt', 'BR')), isTrue);
    expect(override.isSupported(const Locale('sw')), isFalse);
  });

  testWidgets('a screen under the override draws in its first frame', (
    tester,
  ) async {
    // `Localizations` renders nothing until every delegate has loaded, so an
    // override whose `load` is asynchronous blanks the whole app for a frame
    // — and a tap in that frame lands on nothing.
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: <LocalizationsDelegate<dynamic>>[
          CarinaLocalizationsOverride(_englishOnly),
          ...CarinaLocalizations.localizationsDelegates,
        ],
        supportedLocales: CarinaLocalizations.supportedLocales,
        home: const Scaffold(body: Text('drawn')),
      ),
    );

    expect(find.text('drawn'), findsOneWidget);
  });
}
