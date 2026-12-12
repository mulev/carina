import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpFab(WidgetTester tester, Widget fab) => tester.pumpWidget(
    MaterialApp(
      theme: CarinaTheme.light(),
      home: Scaffold(body: const SizedBox.shrink(), floatingActionButton: fab),
    ),
  );

  Future<void> tapMainButton(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.add), warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  Iterable<double> opacities(WidgetTester tester) => tester
      .widgetList<Opacity>(find.byType(Opacity))
      .map((widget) => widget.opacity);

  group('CarinaFab guidance anchors', () {
    testWidgets('mainFabKey bounds the collapsed button, not the overlay', (
      tester,
    ) async {
      final anchor = GlobalKey();
      await pumpFab(
        tester,
        CarinaFab.expandable(
          mainFabKey: anchor,
          actions: [
            CarinaFabAction(
              icon: Icons.folder_open,
              label: 'Action 1',
              onPressed: () {},
            ),
          ],
        ),
      );

      expect(find.byKey(anchor), findsOneWidget);
      expect(tester.getSize(find.byKey(anchor)), const Size(56, 56));
      expect(
        tester
            .getRect(find.byKey(anchor))
            .contains(tester.getCenter(find.byIcon(Icons.add))),
        isTrue,
      );
    });

    testWidgets('forceExpanded shows the actions with no tap', (tester) async {
      var called = false;
      await pumpFab(
        tester,
        CarinaFab.expandable(
          forceExpanded: true,
          actions: [
            CarinaFabAction(
              icon: Icons.folder_open,
              label: 'Action 1',
              onPressed: () => called = true,
            ),
          ],
        ),
      );

      expect(find.text('Action 1'), findsOneWidget);
      expect(opacities(tester), isNot(contains(0.0)));

      await tester.tap(find.byIcon(Icons.folder_open));
      await tester.pumpAndSettle();

      expect(called, isTrue);
    });

    testWidgets('a tap on the main button cannot collapse forceExpanded', (
      tester,
    ) async {
      await pumpFab(
        tester,
        CarinaFab.expandable(
          forceExpanded: true,
          actions: [
            CarinaFabAction(
              icon: Icons.folder_open,
              label: 'Action 1',
              onPressed: () {},
            ),
          ],
        ),
      );

      await tapMainButton(tester);
      expect(find.text('Action 1'), findsOneWidget);

      await tapMainButton(tester);

      expect(find.text('Action 1'), findsOneWidget);
      expect(opacities(tester), isNot(contains(0.0)));
    });

    testWidgets('clearing forceExpanded leaves the state the user last chose', (
      tester,
    ) async {
      Widget fab({required bool forced}) => CarinaFab.expandable(
        forceExpanded: forced,
        actions: [
          CarinaFabAction(
            icon: Icons.folder_open,
            label: 'Action 1',
            onPressed: () {},
          ),
        ],
      );

      await pumpFab(tester, fab(forced: true));
      await tapMainButton(tester);

      await pumpFab(tester, fab(forced: false));
      await tester.pumpAndSettle();

      expect(opacities(tester), isNot(contains(0.0)));
    });

    testWidgets('actionKey bounds one action inside the expanded menu', (
      tester,
    ) async {
      final anchor = GlobalKey();
      await pumpFab(
        tester,
        CarinaFab.expandable(
          forceExpanded: true,
          actions: [
            CarinaFabAction(
              icon: Icons.folder_open,
              label: 'Action 1',
              onPressed: () {},
              actionKey: anchor,
            ),
            CarinaFabAction(
              icon: Icons.link,
              label: 'Action 2',
              onPressed: () {},
            ),
          ],
        ),
      );

      final rect = tester.getRect(find.byKey(anchor));

      expect(find.byKey(anchor), findsOneWidget);
      expect(rect.contains(tester.getCenter(find.text('Action 1'))), isTrue);
      expect(rect.contains(tester.getCenter(find.text('Action 2'))), isFalse);
    });
  });
}
