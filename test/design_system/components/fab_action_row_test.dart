import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/carina_test_app.dart';

void main() {
  group('CarinaFabActionRow', () {
    Future<void> pumpRow(
      WidgetTester tester,
      CarinaFabAction action, {
      VoidCallback? onClose,
      Brightness brightness = Brightness.light,
    }) => pumpCarinaApp(
      tester,
      brightness: brightness,
      child: Center(
        child: CarinaFabActionRow(action: action, onClose: onClose ?? () {}),
      ),
    );

    double opacityOf(WidgetTester tester) =>
        tester.widget<Opacity>(find.byType(Opacity)).opacity;

    BoxDecoration pillOf(WidgetTester tester, String label) =>
        tester
                .widget<Container>(
                  find
                      .ancestor(
                        of: find.text(label),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration!
            as BoxDecoration;

    testWidgets('renders the action label and icon', (tester) async {
      await pumpRow(
        tester,
        CarinaFabAction(
          icon: Icons.folder_open,
          label: 'Open File',
          onPressed: () {},
        ),
      );

      expect(find.text('Open File'), findsOneWidget);
      expect(find.byIcon(Icons.folder_open), findsOneWidget);
    });

    testWidgets('tapping the button closes the FAB and runs the action', (
      tester,
    ) async {
      var pressed = false;
      var closed = false;
      await pumpRow(
        tester,
        CarinaFabAction(
          icon: Icons.add,
          label: 'Add',
          onPressed: () => pressed = true,
        ),
        onClose: () => closed = true,
      );

      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(pressed, isTrue);
    });

    testWidgets('tapping the label pill does the same', (tester) async {
      var pressed = false;
      var closed = false;
      await pumpRow(
        tester,
        CarinaFabAction(
          icon: Icons.folder,
          label: 'Add from files',
          onPressed: () => pressed = true,
        ),
        onClose: () => closed = true,
      );

      await tester.tap(find.text('Add from files'));
      await tester.pumpAndSettle();

      expect(pressed, isTrue);
      expect(closed, isTrue);
    });

    testWidgets('a disabled action sits at half opacity', (tester) async {
      await pumpRow(
        tester,
        const CarinaFabAction(
          icon: Icons.link,
          label: 'Disabled',
          onPressed: null,
        ),
      );

      expect(opacityOf(tester), 0.5);
    });

    testWidgets('an enabled action sits at full opacity', (tester) async {
      await pumpRow(
        tester,
        CarinaFabAction(icon: Icons.add, label: 'Enabled', onPressed: () {}),
      );

      expect(opacityOf(tester), 1.0);
    });

    testWidgets('a warning action renders with the warning icon', (
      tester,
    ) async {
      await pumpRow(tester, const CarinaFabAction.warning(label: 'Offline'));

      expect(find.byIcon(Icons.warning_amber), findsOneWidget);
      expect(find.text('Offline'), findsOneWidget);
    });

    testWidgets('a warning action keeps full opacity', (tester) async {
      await pumpRow(tester, const CarinaFabAction.warning(label: 'Warning'));

      expect(opacityOf(tester), 1.0);
    });

    testWidgets('a disabled button fires no callback', (tester) async {
      var closed = false;
      await pumpRow(
        tester,
        const CarinaFabAction(
          icon: Icons.link,
          label: 'Disabled',
          onPressed: null,
        ),
        onClose: () => closed = true,
      );

      await tester.tap(find.byIcon(Icons.link));
      await tester.pumpAndSettle();

      expect(closed, isFalse);
    });

    testWidgets('a disabled label pill fires no callback', (tester) async {
      var closed = false;
      await pumpRow(
        tester,
        const CarinaFabAction(
          icon: Icons.folder,
          label: 'Add from files',
          onPressed: null,
        ),
        onClose: () => closed = true,
      );

      await tester.tap(find.text('Add from files'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(closed, isFalse);
    });

    testWidgets('light mode: the pill uses the tertiary background', (
      tester,
    ) async {
      await pumpRow(
        tester,
        CarinaFabAction(
          icon: Icons.folder_open,
          label: 'Open File',
          onPressed: () {},
        ),
      );

      expect(
        pillOf(tester, 'Open File').color,
        CarinaColorScheme.light.tertiaryBackground,
      );
    });

    testWidgets('dark mode: the pill uses the tertiary background', (
      tester,
    ) async {
      await pumpRow(
        tester,
        CarinaFabAction(
          icon: Icons.folder_open,
          label: 'Open File',
          onPressed: () {},
        ),
        brightness: Brightness.dark,
      );

      expect(
        pillOf(tester, 'Open File').color,
        CarinaColorScheme.dark.tertiaryBackground,
      );
    });

    testWidgets('the label pill carries the elevated shadow', (tester) async {
      await pumpRow(
        tester,
        CarinaFabAction(
          icon: Icons.folder_open,
          label: 'Open File',
          onPressed: () {},
        ),
      );

      expect(
        pillOf(tester, 'Open File').boxShadow,
        CarinaShadowScheme.light.elevated,
      );
    });

    testWidgets('a warning pill tints the warning colour at 15%', (
      tester,
    ) async {
      await pumpRow(tester, const CarinaFabAction.warning(label: 'Offline'));

      expect(
        pillOf(tester, 'Offline').color,
        CarinaColorScheme.light.warning.withValues(alpha: 0.15),
      );
    });

    testWidgets('actionKey bounds the row, not the screen', (tester) async {
      final anchor = GlobalKey();
      await pumpRow(
        tester,
        CarinaFabAction(
          icon: Icons.folder_open,
          label: 'Open File',
          onPressed: () {},
          actionKey: anchor,
        ),
      );

      final rect = tester.getRect(find.byKey(anchor));

      expect(find.byKey(anchor), findsOneWidget);
      expect(rect.contains(tester.getCenter(find.text('Open File'))), isTrue);
      expect(
        rect.contains(tester.getCenter(find.byIcon(Icons.folder_open))),
        isTrue,
      );
      expect(
        rect.width,
        lessThan(tester.getSize(find.byType(MaterialApp)).width),
      );
    });
  });
}
