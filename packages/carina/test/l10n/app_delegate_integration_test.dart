// One MaterialApp carrying everything an app really registers: Phase 4's two
// fallback delegates, an app override, carina's own delegates, the app's own
// localizations and the locale-name delegate. The point of the suite is that
// none of them shadows another.
import 'package:carina/l10n.dart';
import 'package:carina/l10n/carina_localizations_en.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localized_locales/flutter_localized_locales.dart';
import 'package:flutter_test/flutter_test.dart';

/// The stand-in for an app's own generated localizations.
class _AppStrings {
  const _AppStrings(this.greeting);

  final String greeting;

  static const _greetings = <String, String>{
    'en': 'Welcome',
    'lb': 'Wëllkomm',
    'pt_BR': 'Bem-vindo',
  };

  static _AppStrings of(BuildContext context) =>
      Localizations.of<_AppStrings>(context, _AppStrings)!;
}

class _AppStringsDelegate extends LocalizationsDelegate<_AppStrings> {
  const _AppStringsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<_AppStrings> load(Locale locale) async =>
      _AppStrings(_AppStrings._greetings[_key(locale)] ?? 'Welcome');

  @override
  bool shouldReload(_AppStringsDelegate old) => false;

  static String _key(Locale locale) => locale.countryCode == null
      ? locale.languageCode
      : '${locale.languageCode}_${locale.countryCode}';
}

/// Replaces exactly one carina string, and only in English.
class _AppEn extends CarinaLocalizationsEn {
  @override
  String get commonGotIt => 'Understood';
}

CarinaLocalizations _overrideEnglish(Locale locale, CarinaLocalizations base) =>
    locale.languageCode == 'en' ? _AppEn() : base;

typedef _Resolved = ({
  String carinaRetry,
  String carinaLoading,
  String carinaGotIt,
  String appGreeting,
  String materialCancel,
  String languageName,
});

Future<_Resolved> _pump(WidgetTester tester, Locale locale) async {
  late _Resolved resolved;
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: <LocalizationsDelegate<dynamic>>[
        const FallbackMaterialLocalizationsDelegate(),
        const FallbackCupertinoLocalizationsDelegate(),
        CarinaLocalizationsOverride(_overrideEnglish),
        ...CarinaLocalizations.localizationsDelegates,
        const _AppStringsDelegate(),
        LocaleNamesLocalizationsDelegate(),
      ],
      supportedLocales: CarinaLocalizations.supportedLocales,
      localeResolutionCallback: resolveLocale,
      home: Builder(
        builder: (context) {
          resolved = (
            carinaRetry: context.carinaL10n.commonRetry,
            carinaLoading: context.carinaL10n.commonLoading,
            carinaGotIt: context.carinaL10n.commonGotIt,
            appGreeting: _AppStrings.of(context).greeting,
            materialCancel: MaterialLocalizations.of(context).cancelButtonLabel,
            languageName: localizedLanguageName(context, 'nl'),
          );
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return resolved;
}

void main() {
  testWidgets('en — carina, the app and the override share one tree', (
    tester,
  ) async {
    final resolved = await _pump(tester, const Locale('en'));

    expect(resolved.carinaRetry, 'Retry');
    expect(resolved.appGreeting, 'Welcome');
    expect(
      resolved.carinaGotIt,
      'Understood',
      reason: 'the override is listed first, so it claims the slot',
    );
    expect(resolved.languageName, 'Dutch');
  });

  testWidgets('lb — carina strings load and Material chrome falls back', (
    tester,
  ) async {
    final resolved = await _pump(tester, const Locale('lb'));

    expect(resolved.carinaRetry, 'Nach eng Kéier probéieren');
    expect(resolved.appGreeting, 'Wëllkomm');
    expect(
      resolved.carinaGotIt,
      'Verstanen',
      reason: 'the override returns base for every locale but en',
    );
    expect(
      resolved.materialCancel,
      'Abbrechen',
      reason:
          'flutter_localizations ships no lb strings, so Phase 4 fallback '
          'delegate serves German rather than letting the app fail to build',
    );
  });

  testWidgets('pt_BR — the regional ARB wins over the language one', (
    tester,
  ) async {
    final resolved = await _pump(tester, const Locale('pt', 'BR'));

    expect(
      resolved.carinaRetry,
      'Tentar novamente',
      reason: 'shared with pt, so this one only proves the locale loaded',
    );
    expect(
      resolved.carinaLoading,
      'Carregando...',
      reason:
          'pt_BR must not degrade to the European Portuguese file, which '
          'reads "A carregar..."',
    );
    expect(resolved.appGreeting, 'Bem-vindo');
  });
}
