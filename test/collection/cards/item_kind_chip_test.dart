import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/donor_item_kinds.dart';

/// What survives of the donor's `DsBookFormat` suite.
///
/// The enum is gone — the kinds are the app's registry now — so the three
/// enum-case assertions become three app-declared kinds, and the live dot,
/// which the donor read off the enum, is asserted as the caller's flag.
void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(body: child),
  );

  group('ItemKindChip', () {
    testWidgets('renders the kind glyph in a tinted chip', (tester) async {
      await tester.pumpWidget(wrap(const ItemKindChip(kind: epubKind)));

      final chip = find.byKey(ItemKindChip.chipKey);
      expect(chip, findsOneWidget);
      expect(find.byIcon(Icons.menu_book), findsOneWidget);
      expect(
        tester.widget<CarinaChip>(chip).variant,
        CarinaChipVariant.tintedPrimary,
      );
    });

    testWidgets('renders a second kind with its own glyph', (tester) async {
      await tester.pumpWidget(wrap(const ItemKindChip(kind: audiobookKind)));

      expect(find.byIcon(Icons.headphones), findsOneWidget);
    });

    testWidgets('renders a kind that is not a file at all', (tester) async {
      await tester.pumpWidget(wrap(const ItemKindChip(kind: succulentKind)));

      expect(find.byIcon(Icons.spa), findsOneWidget);
    });

    testWidgets('showsLiveDot true overlays the live dot', (tester) async {
      await tester.pumpWidget(
        wrap(const ItemKindChip(kind: audiobookKind, showsLiveDot: true)),
      );

      expect(find.byKey(CarinaChip.liveDotKey), findsOneWidget);
      expect(
        tester.widget<CarinaChip>(find.byKey(ItemKindChip.chipKey)).liveDot,
        isTrue,
      );
    });

    testWidgets('showsLiveDot false draws no live dot', (tester) async {
      await tester.pumpWidget(wrap(const ItemKindChip(kind: audiobookKind)));

      expect(find.byKey(CarinaChip.liveDotKey), findsNothing);
    });

    testWidgets('the chip is drawn, not announced', (tester) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(wrap(const ItemKindChip(kind: epubKind)));

      expect(find.bySemanticsLabel('EPUB'), findsNothing);
      handle.dispose();
    });
  });
}
