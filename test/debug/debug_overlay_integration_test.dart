import 'dart:async';

import 'package:carina/debug.dart';
import 'package:carina/design_system.dart';
import 'package:carina/l10n.dart';
import 'package:carina/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(LocaleNotifier.resetForTesting);

  testWidgets('a trigger restores the badge, and the locale action rebuilds '
      'the app under the chosen locale', (tester) async {
    final trigger = StreamController<void>.broadcast(sync: true);
    addTearDown(trigger.close);

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: LocaleNotifier.instance,
        builder: (_, _) => MaterialApp(
          theme: CarinaTheme.light(),
          locale: LocaleNotifier.instance.locale,
          localizationsDelegates: CarinaLocalizations.localizationsDelegates,
          supportedLocales: CarinaLocalizations.supportedLocales,
          home: Scaffold(
            body: CarinaDebugOverlay(
              actions: [
                ...CarinaDebugActions.builtIn,
                CarinaDebugAction(
                  label: 'App action',
                  panelBuilder: (_) => const Text('app panel'),
                ),
              ],
              triggers: [trigger.stream],
              child: Builder(
                builder: (context) => Text(context.carinaL10n.commonRetry),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Retry'), findsOneWidget);

    await tester.longPress(find.text('DEV'));
    await tester.pump();
    expect(find.text('DEV'), findsNothing);

    trigger.add(null);
    await tester.pump();
    expect(find.text('DEV'), findsOneWidget);

    await tester.tap(find.text('DEV'));
    await tester.pumpAndSettle();
    expect(find.text('Fire toasts'), findsOneWidget);
    expect(find.text('Locale override'), findsOneWidget);
    expect(find.text('App action'), findsOneWidget);

    await tester.tap(find.text('Locale override'));
    await tester.pumpAndSettle();
    expect(find.text('Using device locale'), findsOneWidget);

    final target = CarinaLocalizations.supportedLocales.first;
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();

    expect(find.text('Using device locale'), findsNothing);
    expect(LocaleNotifier.instance.locale, target);
    expect(find.text('Retry'), findsNothing);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });
}
