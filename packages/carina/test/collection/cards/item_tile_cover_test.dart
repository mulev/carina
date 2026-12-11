import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:carina/items.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ItemTileCover', () {
    // The cover is given a fixed box and an explicit device pixel ratio, so
    // the expected decode ceiling is arithmetic rather than a guess.
    Widget wrap(
      Widget child, {
      double dpr = 2.0,
      double height = 233,
      ThemeData? theme,
    }) => MaterialApp(
      theme: theme ?? CarinaTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(devicePixelRatio: dpr),
        child: Scaffold(
          body: Center(
            child: SizedBox(width: 156, height: height, child: child),
          ),
        ),
      ),
    );

    // The donor's 📖 glyph is book vocabulary rendered as art; carina draws
    // the card's own surface beneath it, and that surface is what the
    // fallback cases assert on.
    final cardSurface = find.byWidgetPredicate(
      (widget) =>
          widget is ColoredBox &&
          widget.color == CarinaColorScheme.light.secondaryBackground,
    );

    // Image.file does a real async read that never completes inside the
    // fake-async zone a widget test runs in, so the errorBuilder fallback is
    // driven for real until it renders (bounded, so a regression still fails).
    Future<void> settleCoverLoad(WidgetTester tester) async {
      await tester.runAsync(() async {
        for (var i = 0; i < 20 && cardSurface.evaluate().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
          await tester.pump();
        }
      });
      await tester.pump();
    }

    testWidgets('decodes the cover at the box height in physical pixels', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(const ItemTileCover(cover: FileCover('/nonexistent/cover.jpg'))),
      );

      final image = tester.widget<Image>(find.byType(Image));
      final resize = image.image as ResizeImage;
      expect(resize.height, 466);
      expect(resize.width, isNull);
      expect(
        (resize.imageProvider as FileImage).file.path,
        '/nonexistent/cover.jpg',
      );

      await settleCoverLoad(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('derives the ceiling from the box, never a constant', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const ItemTileCover(cover: FileCover('/nonexistent/cover.jpg')),
          dpr: 3,
          height: 100,
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect((image.image as ResizeImage).height, 300);

      await settleCoverLoad(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('floors the ceiling at 1 pixel in a zero-height box', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const ItemTileCover(cover: FileCover('/nonexistent/cover.jpg')),
          height: 0,
        ),
      );

      final image = tester.widget<Image>(find.byType(Image));
      expect((image.image as ResizeImage).height, 1);

      await settleCoverLoad(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders the card surface when cover is null', (tester) async {
      await tester.pumpWidget(wrap(const ItemTileCover()));

      expect(find.byType(Image), findsNothing);
      expect(cardSurface, findsOneWidget);
    });

    testWidgets('renders the card surface for a non-file cover', (
      tester,
    ) async {
      // Only a file cover draws here: a collection tile draws art the app
      // already has on disk.
      await tester.pumpWidget(
        wrap(
          const ItemTileCover(cover: NetworkCover('https://example.com/c.jpg')),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(cardSurface, findsOneWidget);
    });

    testWidgets(
      'draws the app\'s placeholder over the card surface when there is no art',
      (tester) async {
        await tester.pumpWidget(
          wrap(const ItemTileCover(placeholder: Text('📖'))),
        );

        expect(cardSurface, findsOneWidget);
        expect(find.text('📖'), findsOneWidget);
      },
    );

    // The backdrop under a missing cover is the card's own surface in every
    // palette — the colour main's cover container carried
    // (`ds_book_cover.dart:47-54` at `3eb75a2e`). `fill` is a mid-grey the
    // tile never sat on, and the two roles differ in all three palettes.
    final palettes = <(String, ThemeData, CarinaColorScheme)>[
      ('light', CarinaTheme.light(), CarinaColorScheme.light),
      ('dark', CarinaTheme.dark(), CarinaColorScheme.dark),
      (
        'reading',
        CarinaTheme.light(
          overrides: const CarinaThemeOverrides(
            lightColors: CarinaColorScheme.sepia,
          ),
        ),
        CarinaColorScheme.sepia,
      ),
    ];

    for (final (name, theme, palette) in palettes) {
      testWidgets('draws the placeholder on the card surface — $name', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const ItemTileCover(placeholder: Text('📖')), theme: theme),
        );

        final backdrop = tester.widget<ColoredBox>(
          find
              .ancestor(of: find.text('📖'), matching: find.byType(ColoredBox))
              .first,
        );
        expect(backdrop.color, palette.secondaryBackground);
        expect(backdrop.color, isNot(palette.fill));
      });
    }

    testWidgets('draws nothing of its own when no placeholder is given', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ItemTileCover()));

      // The glyph that says "nothing here" is the app's domain; a framework
      // that picked one would be picking it for every app.
      expect(find.byType(Text), findsNothing);
    });

    testWidgets('renders the progress strip only when progress exists', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ItemTileCover(progress: 0.42)));

      final fractionBox = tester.widget<FractionallySizedBox>(
        find.byType(FractionallySizedBox),
      );
      expect(fractionBox.widthFactor, 0.42);

      await tester.pumpWidget(wrap(const ItemTileCover()));

      expect(find.byType(FractionallySizedBox), findsNothing);
    });

    testWidgets('the progress strip uses the progressBarStrip token', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ItemTileCover(progress: 0.5)));

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Positioned &&
              widget.height == CarinaSpacing.progressBarStrip &&
              widget.bottom == 0,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.color == CarinaColorScheme.progressBarScrim,
        ),
        findsOneWidget,
      );
    });

    // The art announces nothing. The tile around it composes one label,
    // progress sentence included, so a strip or a surface that spoke for
    // itself here would be the second announcement.
    testWidgets('contributes no semantics node, progress and all', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        wrap(
          Semantics(
            container: true,
            label: 'probe',
            child: ItemTileCover(progress: 0.42),
          ),
        ),
      );

      final node = tester.getSemantics(find.byType(ItemTileCover));
      expect(node, matchesSemantics(label: 'probe'));
      expect(node.childrenCount, 0);
      handle.dispose();
    });

    testWidgets('desaturates the art only for a completed item', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ItemTileCover(isCompleted: true)));

      expect(find.byType(ColorFiltered), findsOneWidget);
      expect(
        tester.widget<ColorFiltered>(find.byType(ColorFiltered)).colorFilter,
        ItemTileCover.completedFilter,
      );

      await tester.pumpWidget(wrap(const ItemTileCover()));

      expect(find.byType(ColorFiltered), findsNothing);
    });

    testWidgets('applies coverKey to the cover container', (tester) async {
      final key = GlobalKey();

      await tester.pumpWidget(wrap(ItemTileCover(coverKey: key)));

      expect(find.byKey(key), findsOneWidget);
    });
  });
}
