import 'package:carina/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<CarinaLocalizations> _readL10n(
  WidgetTester tester,
  Widget Function(Widget) wrap,
) async {
  late CarinaLocalizations l10n;
  await tester.pumpWidget(
    wrap(
      Builder(
        builder: (context) {
          l10n = context.carinaL10n;
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return l10n;
}

void main() {
  testWidgets('with the delegate registered, the German string wins', (
    tester,
  ) async {
    final l10n = await _readL10n(
      tester,
      (child) => MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: CarinaLocalizations.localizationsDelegates,
        supportedLocales: CarinaLocalizations.supportedLocales,
        home: child,
      ),
    );

    expect(l10n.commonRetry, 'Erneut versuchen');
  });

  testWidgets('with no delegate registered, English is served', (tester) async {
    final l10n = await _readL10n(tester, (child) => MaterialApp(home: child));

    expect(
      l10n.commonRetry,
      'Retry',
      reason:
          'a carina widget dropped into an app that forgot '
          'CarinaLocalizations.delegate must render its label, not throw',
    );
  });

  testWidgets('an unpinned localized app still resolves English', (
    tester,
  ) async {
    expect(tester.platformDispatcher.locale, const Locale('en'));

    final l10n = await _readL10n(
      tester,
      (child) => MaterialApp(
        localizationsDelegates: CarinaLocalizations.localizationsDelegates,
        supportedLocales: CarinaLocalizations.supportedLocales,
        home: child,
      ),
    );

    expect(
      l10n.commonRetry,
      'Retry',
      reason:
          'test/flutter_test_config.dart pins the platform locale to en, so '
          'an app that names no locale resolves English on every machine',
    );
  });
}
