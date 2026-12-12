import 'dart:math' as math;

import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(body: child),
  );

  Finder textIn(Finder chip) =>
      find.descendant(of: chip, matching: find.byType(Text));
  Finder iconIn(Finder chip) =>
      find.descendant(of: chip, matching: find.byType(Icon));

  group('CarinaChip', () {
    group('content branches', () {
      testWidgets('renders the label and no icon when only label is set', (
        tester,
      ) async {
        await tester.pumpWidget(wrap(const CarinaChip(label: 'EN')));

        expect(find.text('EN'), findsOneWidget);
        expect(iconIn(find.byType(CarinaChip)), findsNothing);
      });

      testWidgets('renders the icon and no label when only icon is set', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const CarinaChip(icon: Icons.podcasts_rounded)),
        );

        expect(find.byIcon(Icons.podcasts_rounded), findsOneWidget);
        expect(textIn(find.byType(CarinaChip)), findsNothing);
      });

      testWidgets('renders both icon and label together', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaChip(label: 'EN', icon: Icons.podcasts_rounded)),
        );

        expect(find.text('EN'), findsOneWidget);
        expect(find.byIcon(Icons.podcasts_rounded), findsOneWidget);
      });

      testWidgets('asserts when neither label nor icon is provided', (
        tester,
      ) async {
        expect(() => CarinaChip(), throwsAssertionError);
      });
    });

    group('variants', () {
      testWidgets('coverOverlay renders white bold foreground for icon and '
          'label', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaChip(
              label: 'EN',
              icon: Icons.podcasts_rounded,
              variant: CarinaChipVariant.coverOverlay,
            ),
          ),
        );

        final text = tester.widget<Text>(find.text('EN'));
        expect(text.style?.color, Colors.white);
        expect(text.style?.fontWeight, FontWeight.w600);
        final icon = tester.widget<Icon>(find.byIcon(Icons.podcasts_rounded));
        expect(icon.color, Colors.white);
      });

      testWidgets('tintedPrimary renders primary foreground', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaChip(
              label: 'Dutch',
              variant: CarinaChipVariant.tintedPrimary,
            ),
          ),
        );

        final text = tester.widget<Text>(find.text('Dutch'));
        expect(text.style?.color, CarinaColorScheme.light.primary);
      });

      testWidgets('neutral renders secondaryLabel foreground', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaChip(
              label: 'Fiction',
              variant: CarinaChipVariant.neutral,
            ),
          ),
        );

        final text = tester.widget<Text>(find.text('Fiction'));
        expect(text.style?.color, CarinaColorScheme.light.secondaryLabel);
      });

      testWidgets('every variant builds without error', (tester) async {
        for (final variant in CarinaChipVariant.values) {
          await tester.pumpWidget(
            wrap(CarinaChip(label: 'X', icon: Icons.star, variant: variant)),
          );
          expect(find.byType(CarinaChip), findsOneWidget);
        }
      });
    });

    group('live dot', () {
      testWidgets('overlays the live dot on the icon when liveDot is set', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaChip(
              icon: Icons.headphones_rounded,
              variant: CarinaChipVariant.tintedPrimary,
              liveDot: true,
            ),
          ),
        );

        expect(find.byKey(CarinaChip.liveDotKey), findsOneWidget);
      });

      testWidgets('shows no dot by default', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaChip(icon: Icons.headphones_rounded)),
        );

        expect(find.byKey(CarinaChip.liveDotKey), findsNothing);
      });

      testWidgets('asserts liveDot requires an icon', (tester) async {
        expect(
          () => CarinaChip(label: 'X', liveDot: true),
          throwsAssertionError,
        );
      });
    });

    group('height', () {
      testWidgets('heightFor covers the tallest pill it can render', (
        tester,
      ) async {
        for (final scaler in const [
          TextScaler.noScaling,
          TextScaler.linear(2),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: CarinaTheme.light(),
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: scaler),
                  child: const Scaffold(
                    body: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CarinaChip(label: 'EN'),
                        CarinaChip(icon: Icons.menu_book),
                        CarinaChip(icon: Icons.menu_book, label: 'EN'),
                        CarinaChip(
                          icon: Icons.headphones_rounded,
                          liveDot: true,
                          variant: CarinaChipVariant.tintedPrimary,
                        ),
                        CarinaChip(
                          icon: Icons.star_rounded,
                          label: 'EN',
                          variant: CarinaChipVariant.coverOverlay,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );

          final pills = find.byType(CarinaChip);
          final heights = [
            for (var i = 0; i < 5; i++) tester.getRect(pills.at(i)).height,
          ];
          final reserved = CarinaChip.heightFor(scaler);
          for (final height in heights) {
            expect(reserved, greaterThanOrEqualTo(height));
          }
          expect(reserved, closeTo(heights.reduce(math.max), 1));
        }
      });
    });
  });
}
