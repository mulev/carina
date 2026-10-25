import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/carina_test_app.dart';

void main() {
  group('CarinaIconButton', () {
    testWidgets('keeps a 44pt touch target whatever the glyph size', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: Center(
          child: CarinaIconButton(
            icon: Icons.search,
            size: 12,
            onPressed: () {},
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(CarinaIconButton)),
        const Size(CarinaSpacing.minTouchTarget, CarinaSpacing.minTouchTarget),
      );
      expect(tester.widget<Icon>(find.byType(Icon)).size, 12);
    });

    testWidgets('a null onPressed dims the glyph and swallows the tap', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: const Center(
          child: CarinaIconButton(icon: Icons.search, onPressed: null),
        ),
      );

      expect(
        tester.widget<Icon>(find.byType(Icon)).color,
        CarinaColorScheme.light.primary.withValues(alpha: 0.5),
      );

      await tester.tap(find.byType(CarinaIconButton));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('a tooltip adds a labelled button semantics node', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: Center(
          child: CarinaIconButton(
            icon: Icons.close,
            tooltip: 'Close search',
            onPressed: () {},
          ),
        ),
      );

      expect(
        tester.widget<Tooltip>(find.byType(Tooltip)).message,
        'Close search',
      );

      final semantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byType(Tooltip),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(semantics.properties.button, isTrue);
      expect(semantics.properties.enabled, isTrue);
      expect(semantics.properties.label, 'Close search');
    });

    testWidgets('no tooltip leaves the glyph silent to screen readers', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: Center(
          child: CarinaIconButton(icon: Icons.close, onPressed: () {}),
        ),
      );

      expect(find.byType(Tooltip), findsNothing);
      expect(
        find.descendant(
          of: find.byType(CarinaIconButton),
          matching: find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.label != null,
          ),
        ),
        findsNothing,
      );
      expect(
        find.ancestor(
          of: find.byType(Icon),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
    });

    testWidgets('an explicit colour wins over the primary token', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: Center(
          child: CarinaIconButton(
            icon: Icons.search,
            color: const Color(0xFF112233),
            onPressed: () {},
          ),
        ),
      );

      expect(
        tester.widget<Icon>(find.byType(Icon)).color,
        const Color(0xFF112233),
      );
    });
  });
}
