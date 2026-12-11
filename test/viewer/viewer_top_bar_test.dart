// Ported from fablum's
// `test/features/reader/widgets/reader_controls_overlay_test.dart`: the 6
// `ReaderTopBar` cases and the 2 settings-highlight cases. "renders chapter
// when provided" and "does not render chapter when null" become
// `sectionLabel`; the hard-wired read-aloud button becomes the first user of
// the action slot.
import 'package:carina/design_system.dart';
import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/carina_test_app.dart';

void main() {
  group('ViewerTopBar', () {
    testWidgets('renders the title', (tester) async {
      await pumpCarinaApp(
        tester,
        child: ViewerTopBar(
          title: 'Test Item Title',
          onClose: () {},
          onInteraction: () {},
          onSettingsTap: () {},
        ),
      );

      expect(find.text('Test Item Title'), findsOneWidget);
    });

    testWidgets('renders the section label when provided', (tester) async {
      await pumpCarinaApp(
        tester,
        child: ViewerTopBar(
          title: 'Test Item',
          sectionLabel: 'Section 1: Introduction',
          onClose: () {},
          onInteraction: () {},
          onSettingsTap: () {},
        ),
      );

      expect(find.text('Section 1: Introduction'), findsOneWidget);
    });

    testWidgets('renders no section label when it is null', (tester) async {
      await pumpCarinaApp(
        tester,
        child: ViewerTopBar(
          title: 'Test Item',
          onClose: () {},
          onInteraction: () {},
          onSettingsTap: () {},
        ),
      );

      expect(find.text('Test Item'), findsOneWidget);
      expect(find.byType(Text), findsOneWidget);
    });

    testWidgets('calls onClose when the close button is tapped', (
      tester,
    ) async {
      var closed = false;

      await pumpCarinaApp(
        tester,
        child: ViewerTopBar(
          title: 'Test Item',
          onClose: () => closed = true,
          onInteraction: () {},
          onSettingsTap: () {},
        ),
      );
      await tester.tap(find.byIcon(Icons.close));

      expect(closed, isTrue);
    });

    testWidgets('calls onSettingsTap when the settings button is tapped', (
      tester,
    ) async {
      var settings = false;

      await pumpCarinaApp(
        tester,
        child: ViewerTopBar(
          title: 'Test Item',
          onClose: () {},
          onInteraction: () {},
          onSettingsTap: () => settings = true,
        ),
      );
      await tester.tap(find.byIcon(Icons.tune));

      expect(settings, isTrue);
    });

    testWidgets('calls onInteraction before any button callback', (
      tester,
    ) async {
      var interactions = 0;

      await pumpCarinaApp(
        tester,
        child: ViewerTopBar(
          title: 'Test Item',
          onClose: () {},
          onInteraction: () => interactions++,
          onSettingsTap: () {},
        ),
      );

      await tester.tap(find.byIcon(Icons.close));
      expect(interactions, 1);

      await tester.tap(find.byIcon(Icons.tune));
      expect(interactions, 2);
    });

    testWidgets('omits the settings button when no sheet is wired', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: ViewerTopBar(
          title: 'Test Item',
          onClose: () {},
          onInteraction: () {},
        ),
      );

      expect(find.byIcon(Icons.tune), findsNothing);
      expect(find.byIcon(Icons.close), findsOneWidget);
    });

    testWidgets('renders the app actions between title and settings', (
      tester,
    ) async {
      var pressed = false;

      await pumpCarinaApp(
        tester,
        child: ViewerTopBar(
          title: 'Test Item',
          onClose: () {},
          onInteraction: () {},
          onSettingsTap: () {},
          actions: [
            CarinaIconButton(
              icon: Icons.record_voice_over,
              onPressed: () => pressed = true,
              tooltip: 'Read aloud',
            ),
          ],
        ),
      );
      await tester.tap(find.byIcon(Icons.record_voice_over));

      expect(pressed, isTrue);
    });
  });

  group('ViewerTopBar settings highlight', () {
    testWidgets('the settings glyph takes the primary colour when active', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: ViewerTopBar(
          title: 'Test Item',
          onClose: () {},
          onInteraction: () {},
          onSettingsTap: () {},
          settingsActive: true,
        ),
      );

      final icon = tester.widget<Icon>(find.byIcon(Icons.tune));
      expect(icon.color, CarinaColorScheme.light.primary);
    });

    testWidgets('the settings glyph takes the label colour when inactive', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: ViewerTopBar(
          title: 'Test Item',
          onClose: () {},
          onInteraction: () {},
          onSettingsTap: () {},
        ),
      );

      final icon = tester.widget<Icon>(find.byIcon(Icons.tune));
      expect(icon.color, CarinaColorScheme.light.label);
    });
  });

  group('ViewerTopBar hit path', () {
    testWidgets('the background claims a pointer beside the title', (
      tester,
    ) async {
      var hits = 0;
      await pumpCarinaApp(
        tester,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => hits++,
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: ViewerTopBar(
                title: 'Test Item',
                onClose: () {},
                onInteraction: () {},
              ),
            ),
          ],
        ),
      );

      // Clear of every glyph: with no settings button and no action the whole
      // right half of the row is the title column's empty space.
      await tester.tapAt(
        tester.getRect(find.text('Test Item')).centerRight +
            const Offset(24, 0),
      );

      expect(
        hits,
        0,
        reason:
            'the top bar owns every point inside it — fablum '
            'constraints.md:76, the decision of 2026-11-22',
      );
    });
  });
}
