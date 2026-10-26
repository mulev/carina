import 'package:carina/debug.dart';
import 'package:carina/design_system.dart';
import 'package:carina/l10n.dart';
import 'package:carina/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(LocaleNotifier.resetForTesting);

  Future<void> pumpPanel(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: CarinaTheme.light(),
      home: const Scaffold(body: CarinaLocaleOverridePanel()),
    ),
  );

  testWidgets('the built-in "Locale override" action builds this panel', (
    tester,
  ) async {
    final action = CarinaDebugActions.builtIn.firstWhere(
      (a) => a.label == 'Locale override',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(body: Builder(builder: action.panelBuilder)),
      ),
    );

    expect(find.byType(CarinaLocaleOverridePanel), findsOneWidget);
  });

  testWidgets('shows "Using device locale" when no override is set', (
    tester,
  ) async {
    await pumpPanel(tester);
    expect(find.text('Using device locale'), findsOneWidget);
  });

  testWidgets('lists every supported locale', (tester) async {
    await pumpPanel(tester);

    final listView = tester.widget<ListView>(find.byType(ListView));
    expect(
      (listView.childrenDelegate as SliverChildBuilderDelegate).childCount,
      CarinaLocalizations.supportedLocales.length,
    );
  });

  testWidgets('tapping a locale sets the override', (tester) async {
    await pumpPanel(tester);

    await tester.tap(find.byType(ListTile).first);
    await tester.pump();

    expect(
      LocaleNotifier.instance.locale,
      CarinaLocalizations.supportedLocales.first,
    );
  });

  testWidgets('shows the override tag when one is set', (tester) async {
    LocaleNotifier.instance.setLocale(const Locale('fr'));
    await pumpPanel(tester);

    expect(find.text('Override: fr'), findsOneWidget);
  });

  testWidgets('the reset button clears the override', (tester) async {
    LocaleNotifier.instance.setLocale(const Locale('fr'));
    await pumpPanel(tester);

    await tester.tap(find.text('Reset to device default'));
    await tester.pump();

    expect(LocaleNotifier.instance.locale, isNull);
  });

  testWidgets('no reset button while the device locale is in use', (
    tester,
  ) async {
    await pumpPanel(tester);
    expect(find.text('Reset to device default'), findsNothing);
  });

  testWidgets('the selected locale shows a check', (tester) async {
    LocaleNotifier.instance.setLocale(
      CarinaLocalizations.supportedLocales.first,
    );
    await pumpPanel(tester);

    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('a row without a localized name falls back to its tag', (
    tester,
  ) async {
    await pumpPanel(tester);

    // No LocaleNames delegate in this tree, so the helper returns the code.
    final tag = CarinaLocalizations.supportedLocales.first.toLanguageTag();
    expect(find.text(tag), findsNWidgets(2));
  });
}
