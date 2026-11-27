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

    testWidgets('a null onPressed dims the glyph and lets the tap through', (
      tester,
    ) async {
      var beneath = 0;

      await pumpCarinaApp(
        tester,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => beneath++,
              ),
            ),
            const Center(
              child: CarinaIconButton(icon: Icons.search, onPressed: null),
            ),
          ],
        ),
      );

      expect(
        tester.widget<Icon>(find.byType(Icon)).color,
        CarinaColorScheme.light.primary.withValues(alpha: 0.5),
      );

      await tester.tapAt(tester.getCenter(find.byType(CarinaIconButton)));
      await tester.pump();

      expect(beneath, 1, reason: 'the surface under the glyph took the tap');
    });

    testWidgets('a drag begun over a disabled glyph reaches what is beneath', (
      tester,
    ) async {
      var pans = 0;

      await pumpCarinaApp(
        tester,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (_) => pans++,
              ),
            ),
            const Center(
              child: CarinaIconButton(icon: Icons.search, onPressed: null),
            ),
          ],
        ),
      );

      await tester.dragFrom(
        tester.getCenter(find.byType(CarinaIconButton)),
        const Offset(0, -120),
      );

      expect(
        pans,
        greaterThan(0),
        reason: 'the fall-through takes drags, not only taps',
      );
    });

    testWidgets('an enabled glyph claims the tap off the surface beneath', (
      tester,
    ) async {
      var beneath = 0;
      var pressed = 0;

      await pumpCarinaApp(
        tester,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => beneath++,
              ),
            ),
            Center(
              child: CarinaIconButton(
                icon: Icons.search,
                onPressed: () => pressed++,
              ),
            ),
          ],
        ),
      );

      await tester.tapAt(tester.getCenter(find.byType(CarinaIconButton)));
      await tester.pump();

      expect(pressed, 1);
      expect(beneath, 0);
    });

    testWidgets('a disabled glyph keeps its button semantics node', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();

      await pumpCarinaApp(
        tester,
        child: const Center(
          child: CarinaIconButton(
            icon: Icons.close,
            tooltip: 'Close search',
            onPressed: null,
          ),
        ),
      );

      expect(
        tester.getSemantics(find.byType(CarinaIconButton)),
        isSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          label: 'Close search',
        ),
      );

      semantics.dispose();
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
