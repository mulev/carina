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

  testWidgets('the locale sheet grows to its ceiling, then scrolls to the '
      'last supported locale', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        localizationsDelegates: CarinaLocalizations.localizationsDelegates,
        supportedLocales: CarinaLocalizations.supportedLocales,
        home: Scaffold(
          body: CarinaDebugOverlay(
            actions: CarinaDebugActions.builtIn,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );

    await tester.tap(find.text('DEV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Locale override'));
    await tester.pumpAndSettle();

    // The sheet's own list is the outermost scrollable in the tree; the
    // panel's list is nested inside it.
    ScrollableState sheet() =>
        tester.state<ScrollableState>(find.byType(Scrollable).first);
    double sheetTop() => tester.getTopLeft(find.byType(CarinaBottomSheet)).dy;

    final openedAt = sheetTop();
    expect(sheet().position.pixels, 0);

    // Drag one: the sheet itself takes the delta and grows 0.6 -> 0.85.
    await tester.drag(find.byType(ListTile).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(sheetTop(), lessThan(openedAt));
    expect(sheet().position.pixels, 0);

    // Drag two: at the ceiling, the same gesture scrolls the sheet's list.
    await tester.drag(find.byType(ListTile).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(sheet().position.pixels, greaterThan(0));

    sheet().position.jumpTo(sheet().position.maxScrollExtent);
    await tester.pumpAndSettle();

    final lastRow = find.ancestor(
      of: find.text('zh-TW').last,
      matching: find.byType(ListTile),
    );
    await tester.tap(lastRow);
    await tester.pump();

    expect(LocaleNotifier.instance.locale, const Locale('zh', 'TW'));
  });
}
