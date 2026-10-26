import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/donor_item_kinds.dart';
import '../../helpers/semantics_traversal.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(body: child),
  );

  group('ItemRowMetadata', () {
    testWidgets('renders title only when nothing else is given', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ItemRowMetadata(title: 'Ulysses')));

      expect(find.text('Ulysses'), findsOneWidget);
      expect(find.byType(CarinaChip), findsNothing);
    });

    testWidgets('stacks subtitle, file type, badge, and categories', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const ItemRowMetadata(
            title: 'Ulysses',
            subtitle: 'James Joyce',
            fileType: 'EPUB (no images)',
            badgeLabel: 'EN',
            categories: ['Fiction', 'Classic'],
          ),
        ),
      );

      expect(find.text('James Joyce'), findsOneWidget);
      expect(find.text('EPUB (no images)'), findsOneWidget);
      expect(find.byKey(ItemRowMetadata.badgeKey), findsOneWidget);
      expect(find.text('Fiction'), findsOneWidget);
      expect(find.text('Classic'), findsOneWidget);
    });

    testWidgets('caps category chips at three', (tester) async {
      await tester.pumpWidget(
        wrap(
          const ItemRowMetadata(
            title: 'Ulysses',
            categories: ['A', 'B', 'C', 'D'],
          ),
        ),
      );

      expect(find.text('D'), findsNothing);
      expect(find.byType(CarinaChip), findsNWidgets(3));
    });

    testWidgets('renders the kind glyph before the file type', (tester) async {
      await tester.pumpWidget(
        wrap(
          const ItemRowMetadata(
            title: 'Meditations',
            fileType: 'Audiobook',
            kind: audiobookKind,
            showsLiveDot: true,
          ),
        ),
      );

      expect(find.byKey(ItemKindChip.chipKey), findsOneWidget);
      expect(find.byIcon(Icons.headphones), findsOneWidget);
      expect(find.byKey(CarinaChip.liveDotKey), findsOneWidget);
    });

    testWidgets('the live dot is the caller\'s flag, not the kind\'s', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(const ItemRowMetadata(title: 'Meditations', kind: audiobookKind)),
      );

      expect(find.byKey(ItemKindChip.chipKey), findsOneWidget);
      expect(find.byKey(CarinaChip.liveDotKey), findsNothing);
    });

    // The kind name is part of the row's one label, so the chip itself says
    // nothing — which is also what CarinaChip's own contract promises.
    testWidgets('leaves the kind glyph unannounced', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(
          Semantics(
            container: true,
            label: 'probe',
            child: ItemRowMetadata(title: 'Meditations', kind: epubKind),
          ),
        ),
      );

      expect(find.byKey(ItemKindChip.chipKey), findsOneWidget);
      expect(find.bySemanticsLabel('EPUB'), findsNothing);
      expect(
        semanticsLabelsInTraversalOrder(
          tester.getSemantics(find.byType(ItemRowMetadata)),
        ),
        ['probe'],
        reason: 'the column is drawn, not announced: the row says the words',
      );

      handle.dispose();
    });

    testWidgets('renders the catalog\'s own note verbatim', (tester) async {
      await tester.pumpWidget(
        wrap(
          const ItemRowMetadata(title: 'Balzac Honore de', summary: '18 books'),
        ),
      );

      expect(find.text('18 books'), findsOneWidget);
    });

    testWidgets('renders no note line when there is none', (tester) async {
      await tester.pumpWidget(
        wrap(const ItemRowMetadata(title: 'Balzac Honore de')),
      );

      expect(find.byType(Text), findsOneWidget);
    });

    testWidgets('a category the map names keeps its own button node', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;

      await tester.pumpWidget(
        wrap(
          ItemRowMetadata(
            title: 'Pride and Prejudice',
            categories: const ['Love stories', 'Domestic fiction'],
            categoryActions: {'Love stories': () => taps++},
          ),
        ),
      );

      await tester.tap(find.text('Love stories'));
      await tester.pump();

      expect(taps, 1);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Love stories')),
        containsSemantics(isButton: true),
      );
      handle.dispose();
    });
  });
}
