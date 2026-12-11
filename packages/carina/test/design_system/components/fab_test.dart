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

  Future<void> expand(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.add), warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  Iterable<double> opacities(WidgetTester tester) => tester
      .widgetList<Opacity>(find.byType(Opacity))
      .map((widget) => widget.opacity);

  group('CarinaFabAction', () {
    test('creates an action from its required parameters', () {
      final action = CarinaFabAction(
        icon: Icons.add,
        label: 'Test Action',
        onPressed: () {},
      );

      expect(action.icon, Icons.add);
      expect(action.label, 'Test Action');
      expect(action.onPressed, isNotNull);
      expect(action.isWarning, isFalse);
    });

    test('creates a warning action', () {
      const action = CarinaFabAction.warning(label: 'Warning');

      expect(action.label, 'Warning');
      expect(action.icon, Icons.warning_amber);
      expect(action.onPressed, isNull);
      expect(action.isWarning, isTrue);
    });

    test('allows a null onPressed for the disabled state', () {
      const action = CarinaFabAction(
        icon: Icons.add,
        label: 'Disabled',
        onPressed: null,
      );

      expect(action.onPressed, isNull);
      expect(action.isWarning, isFalse);
    });
  });

  group('CarinaFab', () {
    test('the default constructor asserts without an action source', () {
      expect(CarinaFab.new, throwsAssertionError);
    });

    testWidgets('the simple form renders its icon and fires its callback', (
      tester,
    ) async {
      var tapped = false;
      await pumpFab(tester, CarinaFab.simple(onPressed: () => tapped = true));

      expect(find.byIcon(Icons.add), findsOneWidget);
      await tester.tap(find.byType(CarinaFab));

      expect(tapped, isTrue);
    });

    testWidgets('the expandable form renders with multiple actions', (
      tester,
    ) async {
      await pumpFab(
        tester,
        CarinaFab.expandable(
          actions: [
            CarinaFabAction(
              icon: Icons.folder_open,
              label: 'Action 1',
              onPressed: () {},
            ),
            CarinaFabAction(
              icon: Icons.link,
              label: 'Action 2',
              onPressed: () {},
            ),
          ],
        ),
      );

      expect(find.byType(CarinaFab), findsOneWidget);
    });

    testWidgets('expands on a tap of the main button', (tester) async {
      var called = false;
      await pumpFab(
        tester,
        CarinaFab.expandable(
          actions: [
            CarinaFabAction(
              icon: Icons.folder_open,
              label: 'Action 1',
              onPressed: () => called = true,
            ),
          ],
        ),
      );

      await expand(tester);
      await tester.tap(find.byIcon(Icons.folder_open));
      await tester.pumpAndSettle();

      expect(called, isTrue);
    });

    testWidgets('a second tap on the main button collapses the actions', (
      tester,
    ) async {
      await pumpFab(
        tester,
        CarinaFab.expandable(
          actions: [
            CarinaFabAction(
              icon: Icons.folder_open,
              label: 'Action 1',
              onPressed: () {},
            ),
          ],
        ),
      );

      await expand(tester);
      expect(find.text('Action 1'), findsOneWidget);

      await expand(tester);

      expect(opacities(tester), contains(0.0));
    });

    testWidgets('carries the semantic label a caller supplies', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpFab(
        tester,
        CarinaFab.expandable(
          semanticLabel: 'Open actions menu',
          actions: [
            CarinaFabAction(
              icon: Icons.folder_open,
              label: 'Action 1',
              onPressed: () {},
            ),
          ],
        ),
      );

      expect(find.bySemanticsLabel('Open actions menu'), findsOneWidget);
      handle.dispose();
    });
  });

  group('CarinaFab disabled actions', () {
    testWidgets('a disabled action shows at reduced opacity', (tester) async {
      await pumpFab(
        tester,
        CarinaFab.expandable(
          actions: const [
            CarinaFabAction(
              icon: Icons.link,
              label: 'Disabled',
              onPressed: null,
            ),
          ],
        ),
      );

      await expand(tester);

      expect(opacities(tester), contains(0.5));
    });

    testWidgets('a disabled action does not respond to taps', (tester) async {
      var tapped = false;
      await pumpFab(
        tester,
        CarinaFab.expandable(
          actions: [
            const CarinaFabAction(
              icon: Icons.link,
              label: 'Disabled',
              onPressed: null,
            ),
            CarinaFabAction(
              icon: Icons.folder_open,
              label: 'Enabled',
              onPressed: () => tapped = true,
            ),
          ],
        ),
      );

      await expand(tester);
      await tester.tap(find.byIcon(Icons.link));
      await tester.pumpAndSettle();

      expect(tapped, isFalse);
    });
  });

  group('CarinaFab warning actions', () {
    Future<void> pumpWarning(WidgetTester tester) async {
      await pumpFab(
        tester,
        CarinaFab.expandable(
          actions: const [CarinaFabAction.warning(label: 'Warning')],
        ),
      );
      await expand(tester);
    }

    testWidgets('renders with the warning icon', (tester) async {
      await pumpWarning(tester);

      expect(find.byIcon(Icons.warning_amber), findsOneWidget);
      expect(find.text('Warning'), findsOneWidget);
    });

    testWidgets('is non-interactive and leaves the FAB open', (tester) async {
      await pumpWarning(tester);

      await tester.tap(find.byIcon(Icons.warning_amber));
      await tester.pumpAndSettle();

      expect(find.text('Warning'), findsOneWidget);
    });

    testWidgets('does not take the disabled opacity', (tester) async {
      await pumpWarning(tester);

      expect(opacities(tester), isNot(contains(0.5)));
    });
  });

  group('CarinaFab tap outside', () {
    Future<void> pumpOneAction(WidgetTester tester) => pumpFab(
      tester,
      CarinaFab.expandable(
        actions: [
          CarinaFabAction(
            icon: Icons.folder_open,
            label: 'Action 1',
            onPressed: () {},
          ),
        ],
      ),
    );

    testWidgets('closes an expanded FAB', (tester) async {
      await pumpOneAction(tester);
      await expand(tester);
      expect(find.text('Action 1'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(opacities(tester), contains(0.0));
    });

    testWidgets('does not affect the simple form', (tester) async {
      var tapped = false;
      await pumpFab(tester, CarinaFab.simple(onPressed: () => tapped = true));

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byType(CarinaFab), findsOneWidget);

      await tester.tap(find.byType(CarinaFab));

      expect(tapped, isTrue);
    });

    testWidgets('re-opens correctly after a tap outside', (tester) async {
      await pumpOneAction(tester);
      await expand(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await expand(tester);

      expect(opacities(tester), contains(1.0));
    });
  });

  group('CarinaFab mixed states', () {
    testWidgets('handles enabled, disabled and warning actions together', (
      tester,
    ) async {
      var tapped = false;
      await pumpFab(
        tester,
        CarinaFab.expandable(
          actions: [
            const CarinaFabAction.warning(label: 'Warning'),
            CarinaFabAction(
              icon: Icons.folder_open,
              label: 'Enabled',
              onPressed: () => tapped = true,
            ),
            const CarinaFabAction(
              icon: Icons.link,
              label: 'Disabled',
              onPressed: null,
            ),
          ],
        ),
      );

      await expand(tester);
      expect(find.text('Warning'), findsOneWidget);
      expect(find.text('Enabled'), findsOneWidget);
      expect(find.text('Disabled'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.folder_open));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });
  });
}
