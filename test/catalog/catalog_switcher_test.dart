// Ported from fablum's opds_catalog_switcher_test.dart,
// opds_catalog_switcher_list_test.dart and opds_feed_list_sheet_test.dart. The
// donor's list read a repository and probed every row; carina's takes the rows
// as values, which is what takes the store and the probe out of the suite.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  const records = [
    CatalogSourceRecord(
      id: '1',
      title: 'A source',
      address: 'https://source.test:8080/front',
      isSelected: true,
      isRemovable: false,
      isReachable: true,
    ),
    CatalogSourceRecord(
      id: '2',
      title: 'Another source',
      address: 'https://other.test/front',
      isReachable: false,
    ),
    CatalogSourceRecord(
      id: '3',
      title: 'A third',
      address: 'https://third.test/front',
    ),
  ];

  group('the list', () {
    Future<
      ({
        List<String> chosen,
        List<String> removed,
        ValueNotifier<List<CatalogSourceRecord>> live,
      })
    >
    pumpList(
      WidgetTester tester, {
      bool withRemoval = true,
      String? removeTooltip,
    }) async {
      final chosen = <String>[];
      final removed = <String>[];
      final live = ValueNotifier<List<CatalogSourceRecord>>(records);
      addTearDown(live.dispose);
      await pumpChrome(
        tester,
        CatalogSwitcherList(
          records: live,
          removeTooltip: removeTooltip,
          onChosen: (record) => chosen.add(record.id),
          onRemove: withRemoval ? (record) => removed.add(record.id) : null,
        ),
      );
      return (chosen: chosen, removed: removed, live: live);
    }

    testWidgets('every saved source is a row, in the app\'s own order', (
      tester,
    ) async {
      await pumpList(tester);

      expect(find.text('A source'), findsOneWidget);
      expect(find.text('Another source'), findsOneWidget);
      expect(find.text('A third'), findsOneWidget);
    });

    testWidgets('the host is written as a person would write it', (
      tester,
    ) async {
      await pumpList(tester);

      expect(find.text('source.test:8080'), findsOneWidget);
    });

    testWidgets('a source that did not answer says so and dims', (
      tester,
    ) async {
      await pumpList(tester);

      expect(find.text('other.test · not answering today'), findsOneWidget);
      expect(find.byType(Opacity), findsWidgets);
    });

    testWidgets('a source still being probed carries a spinner', (
      tester,
    ) async {
      await pumpList(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('the source on screen behind the switcher is ticked', (
      tester,
    ) async {
      await pumpList(tester);

      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('a dimmed row is still a row', (tester) async {
      final recorded = await pumpList(tester);

      await tester.tap(find.text('Another source'));
      expect(recorded.chosen, ['2']);
    });

    testWidgets('a source the app marked unremovable offers no removal', (
      tester,
    ) async {
      await pumpList(tester);

      expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
    });

    testWidgets('removal is the app\'s to confirm and to carry out', (
      tester,
    ) async {
      final recorded = await pumpList(tester);

      await tester.tap(find.byIcon(Icons.delete_outline).first);
      expect(recorded.removed, ['2']);
    });

    testWidgets('a host that cannot remove draws no removal control', (
      tester,
    ) async {
      await pumpList(tester, withRemoval: false);

      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });

    testWidgets('a verdict that lands while the list is open reaches it', (
      tester,
    ) async {
      final recorded = await pumpList(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      recorded.live.value = [
        for (final record in records)
          if (record.isReachable == null)
            CatalogSourceRecord(
              id: record.id,
              title: record.title,
              address: record.address,
              isReachable: false,
            )
          else
            record,
      ];
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('third.test · not answering today'), findsOneWidget);
    });

    testWidgets('a source the app removed leaves the list', (tester) async {
      final recorded = await pumpList(tester);

      recorded.live.value = [
        for (final record in records)
          if (record.id != '2') record,
      ];
      await tester.pump();

      expect(find.text('Another source'), findsNothing);
      expect(find.text('A source'), findsOneWidget);
    });

    testWidgets('the removal control carries the app\'s own word', (
      tester,
    ) async {
      await pumpList(tester, removeTooltip: 'Delete');

      expect(
        tester.widget<Tooltip>(find.byType(Tooltip).first).message,
        'Delete',
      );
    });

    testWidgets('the removal glyph wears the same neutral as the check', (
      tester,
    ) async {
      await pumpList(tester);

      final trash = tester.widget<Icon>(
        find.byIcon(Icons.delete_outline).first,
      );
      expect(trash.color, CarinaColorScheme.light.label);

      // The check names no colour of its own, so the colour it paints is the
      // ambient one — reading `Icon.color` here would read null.
      final check = IconTheme.of(
        tester.element(find.byIcon(Icons.check)),
      ).color;
      expect(check, trash.color);
    });
  });

  group('which container the switcher opens in', () {
    Future<List<String>> openSwitcher(
      WidgetTester tester, {
      required Size size,
      bool withAnchor = true,
    }) async {
      final chosen = <String>[];
      final key = GlobalKey();
      late BuildContext context;
      await pumpChrome(
        tester,
        Builder(
          builder: (inner) {
            context = inner;
            return Align(
              alignment: Alignment.topLeft,
              child: SizedBox(key: key, width: 100, height: 44),
            );
          },
        ),
        size: size,
      );

      unawaited(
        CatalogSwitcher.show(
          context: context,
          records: ValueNotifier(records),
          anchorKey: withAnchor ? key : null,
          onChosen: (record) => chosen.add(record.id),
        ),
      );
      // Not pumpAndSettle: a row still being probed draws a spinner, and an
      // indeterminate one schedules frames forever.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      return chosen;
    }

    testWidgets('the single-column band gets a sheet', (tester) async {
      await openSwitcher(tester, size: phoneWindow);

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Catalogs'), findsOneWidget);
    });

    testWidgets('a wide window with an anchor gets a menu', (tester) async {
      await openSwitcher(tester, size: railWindow);

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(CatalogSwitcherList), findsOneWidget);
    });

    testWidgets('a caller with nothing to anchor gets the sheet', (
      tester,
    ) async {
      await openSwitcher(tester, size: railWindow, withAnchor: false);

      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('choosing a row reports it once', (tester) async {
      final chosen = await openSwitcher(tester, size: railWindow);

      await tester.tap(find.text('A third'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(chosen, ['3']);
    });

    testWidgets('the sheet reports the row it was dismissed with', (
      tester,
    ) async {
      final chosen = await openSwitcher(tester, size: phoneWindow);

      await tester.tap(find.text('A third'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(chosen, ['3']);
    });
  });
}
