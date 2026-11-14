import 'dart:io';

import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:carina/items.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/donor_item_kinds.dart';
import '../../helpers/semantics_traversal.dart';

void main() {
  group('CarinaItemTile', () {
    // Height must accommodate AspectRatio(0.67) cover + the metadata strip:
    // 200/0.67 ≈ 298px cover + ~88px strip (chips + 2-line title + subtitle).
    Widget wrap(Widget widget) => MaterialApp(
      theme: CarinaTheme.light(),
      home: Scaffold(body: SizedBox(width: 200, height: 400, child: widget)),
    );

    // The donor drew a 📖 glyph where a cover was missing. Carina draws the
    // card's own surface and leaves the glyph to the app: an emoji that names
    // a domain is content, and content is the app's.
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

    List<Text> textsOf(WidgetTester tester) =>
        tester.widgetList<Text>(find.byType(Text)).toList();

    group('rendering', () {
      testWidgets('renders the item title', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test Item Title')),
        );

        expect(find.text('Test Item Title'), findsOneWidget);
      });

      // Changed from the donor, deliberately: it asserted the word "Unknown".
      // Carina ships no fallback word — the caller passes one if it wants one.
      testWidgets('renders an empty title line when the title is empty', (
        tester,
      ) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: '')));

        final texts = textsOf(tester);
        expect(texts, hasLength(2));
        expect(texts.first.data, '');
      });

      testWidgets('renders the subtitle when provided', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(title: 'Test Item', subtitle: 'Test Author'),
          ),
        );

        expect(find.text('Test Author'), findsOneWidget);
      });

      // Changed from the donor: it asserted "Unknown author". A null subtitle
      // renders an empty line, which keeps the strip's height stable.
      testWidgets('renders an empty subtitle line when subtitle is null', (
        tester,
      ) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Test Item')));

        expect(find.text('Test Item'), findsOneWidget);
        final texts = textsOf(tester);
        expect(texts, hasLength(2));
        expect(texts.last.data, '');
      });

      // Changed from the donor: it asserted find.text('📖').
      testWidgets('renders the card surface when there is no cover', (
        tester,
      ) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Test Item')));

        expect(cardSurface, findsOneWidget);
      });

      testWidgets('renders the card surface when the cover file is missing', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(
              title: 'Test Item',
              cover: CoverSource.file('/nonexistent/cover.jpg'),
            ),
          ),
        );

        final image = tester.widget<Image>(find.byType(Image));
        final resize = image.image as ResizeImage;
        expect(resize.height, isNotNull);
        expect(
          (resize.imageProvider as FileImage).file.path,
          '/nonexistent/cover.jpg',
        );

        await settleCoverLoad(tester);
        expect(tester.takeException(), isNull);

        expect(cardSurface, findsOneWidget);
      });

      testWidgets(
        'renders the card surface when the cover exists but is not decodable',
        (tester) async {
          final tempDir = Directory.systemTemp.createTempSync('cover_test_');
          final corruptPath = '${tempDir.path}/corrupt_cover.png';
          File(corruptPath).writeAsBytesSync(<int>[0x01, 0x02, 0x03, 0x04]);
          addTearDown(() => tempDir.deleteSync(recursive: true));

          await tester.pumpWidget(
            wrap(
              CarinaItemTile(
                title: 'Test Item',
                cover: CoverSource.file(corruptPath),
              ),
            ),
          );

          await settleCoverLoad(tester);

          expect(tester.takeException(), isNull);
          expect(cardSurface, findsOneWidget);

          final image = tester.widget<Image>(find.byType(Image));
          final fallback = image.errorBuilder!(
            tester.element(find.byType(Image)),
            Exception('decode failed'),
            StackTrace.current,
          );

          await tester.pumpWidget(wrap(fallback));

          expect(cardSurface, findsOneWidget);
        },
      );

      testWidgets('builds the Image without probing the filesystem first', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(
              title: 'Test Item',
              cover: CoverSource.file('/nonexistent/probe.jpg'),
            ),
          ),
        );

        final image = tester.widget<Image>(find.byType(Image));
        final resize = image.image as ResizeImage;
        expect(resize.height, isNotNull);
        expect(
          (resize.imageProvider as FileImage).file.path,
          '/nonexistent/probe.jpg',
        );
        expect(cardSurface, findsNothing);

        await settleCoverLoad(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('renders the cover image when the file exists', (
        tester,
      ) async {
        final tempDir = Directory.systemTemp.createTempSync('cover_test_');
        final testImagePath = '${tempDir.path}/test_cover.png';
        // A minimal valid 1x1 transparent PNG.
        File(testImagePath).writeAsBytesSync(const <int>[
          0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
          0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
          0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
          0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
          0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
          0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
          0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
          0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
          0x42, 0x60, 0x82,
        ]);
        addTearDown(() => tempDir.deleteSync(recursive: true));

        await tester.pumpWidget(
          wrap(
            CarinaItemTile(
              title: 'Test Item',
              cover: CoverSource.file(testImagePath),
            ),
          ),
        );

        expect(find.byType(Image), findsOneWidget);
        expect(cardSurface, findsNothing);
      });
    });

    group('delete button', () {
      testWidgets('shows the delete badge when showDeleteButton is true', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(title: 'Test Item', showDeleteButton: true),
          ),
        );

        expect(find.byIcon(Icons.remove), findsOneWidget);
      });

      testWidgets('hides the delete badge when showDeleteButton is false', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(title: 'Test Item', showDeleteButton: false),
          ),
        );

        expect(find.byIcon(Icons.remove), findsNothing);
      });

      testWidgets('hides the delete badge by default', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Test Item')));

        expect(find.byIcon(Icons.remove), findsNothing);
      });

      testWidgets('the delete badge fires onDelete', (tester) async {
        var deleted = false;

        await tester.pumpWidget(
          wrap(
            CarinaItemTile(
              title: 'Test Item',
              showDeleteButton: true,
              onDelete: () => deleted = true,
            ),
          ),
        );

        await tester.tap(find.byIcon(Icons.remove));
        await tester.pump();

        expect(deleted, isTrue);
      });
    });

    group('gesture callbacks', () {
      testWidgets('fires onTap when tapped', (tester) async {
        var tapped = false;

        await tester.pumpWidget(
          wrap(CarinaItemTile(title: 'Test Item', onTap: () => tapped = true)),
        );

        await tester.tap(find.text('Test Item'));
        await tester.pump();

        expect(tapped, isTrue);
      });

      testWidgets('fires onLongPress when long-pressed', (tester) async {
        var longPressed = false;

        await tester.pumpWidget(
          wrap(
            CarinaItemTile(
              title: 'Test Item',
              onLongPress: () => longPressed = true,
            ),
          ),
        );

        await tester.longPress(find.text('Test Item'));
        await tester.pump();

        expect(longPressed, isTrue);
      });

      testWidgets('does not crash when onTap is null', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Test Item')));

        await tester.tap(find.text('Test Item'));
        await tester.pump();
      });

      testWidgets('does not crash when onLongPress is null', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Test Item')));

        await tester.longPress(find.text('Test Item'));
        await tester.pump();
      });

      testWidgets('does not crash when onDelete is null', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(title: 'Test Item', showDeleteButton: true),
          ),
        );

        await tester.tap(find.byIcon(Icons.remove));
        await tester.pump();
      });
    });

    group('text overflow handling', () {
      const longTitle =
          'This is a very very very very very very long item title that '
          'should definitely overflow';
      const longSubtitle =
          'This is a very very very very very very long subtitle that '
          'should overflow';

      testWidgets('title truncates with ellipsis when too long', (
        tester,
      ) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: longTitle)));

        final title = tester.widget<Text>(find.text(longTitle));
        expect(title.maxLines, 2);
        expect(title.overflow, TextOverflow.ellipsis);
      });

      testWidgets('subtitle truncates with ellipsis when too long', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(title: 'Test Item', subtitle: longSubtitle),
          ),
        );

        final subtitle = tester.widget<Text>(find.text(longSubtitle));
        expect(subtitle.maxLines, 1);
        expect(subtitle.overflow, TextOverflow.ellipsis);
      });
    });

    group('styling', () {
      testWidgets('title has the subheadline weight and size', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Test Item')));

        final title = tester.widget<Text>(find.text('Test Item'));
        expect(title.style?.fontWeight, FontWeight.w600);
        expect(title.style?.fontSize, 15);
      });

      testWidgets('subtitle has the footnote size', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test Item', subtitle: 'Author')),
        );

        final subtitle = tester.widget<Text>(find.text('Author'));
        expect(subtitle.style?.fontSize, 13);
      });

      testWidgets('the delete badge has a destructive background', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(title: 'Test Item', showDeleteButton: true),
          ),
        );

        final badge = tester.widget<Container>(
          find.ancestor(
            of: find.byIcon(Icons.remove),
            matching: find.byType(Container),
          ),
        );

        expect(
          (badge.decoration as BoxDecoration).color,
          CarinaColorScheme.light.destructive,
        );
      });
    });

    group('accessibility', () {
      testWidgets('exposes a tappable tile semantics label', (tester) async {
        await tester.pumpWidget(
          wrap(
            CarinaItemTile(
              title: 'Test Item',
              subtitle: 'Test Author',
              onTap: () {},
            ),
          ),
        );

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label == 'Test Item, Test Author' &&
                widget.properties.button == true,
          ),
          findsOneWidget,
        );
      });

      testWidgets('the delete control uses the minimum touch target', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(title: 'Test Item', showDeleteButton: true),
          ),
        );

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is SizedBox &&
                widget.width == CarinaSpacing.minTouchTarget &&
                widget.height == CarinaSpacing.minTouchTarget,
          ),
          findsAtLeastNWidgets(1),
        );
      });

      // One node per tile, composed on the tile, with the art and the text
      // that fed the label announcing nothing of their own.
      testWidgets('announces one label, progress and all', (tester) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          wrap(
            CarinaItemTile(
              title: 'Test Item',
              subtitle: 'Test Author',
              progress: 0.42,
              progressSemanticLabel: '42% read',
              onTap: () {},
            ),
          ),
        );

        expect(
          semanticsLabelsInTraversalOrder(
            tester.getSemantics(find.byType(CarinaItemTile)),
          ),
          ['Test Item, Test Author, 42% read'],
        );
        handle.dispose();
      });

      testWidgets('keeps the delete control as its own button node', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          wrap(
            CarinaItemTile(
              title: 'Test Item',
              subtitle: 'Test Author',
              onTap: () {},
              showDeleteButton: true,
              onDelete: () {},
              deleteSemanticLabel: 'Delete',
            ),
          ),
        );

        expect(
          semanticsLabelsInTraversalOrder(
            tester.getSemantics(find.byType(CarinaItemTile)),
          ),
          ['Test Item, Test Author', 'Delete'],
        );
        handle.dispose();
      });

      testWidgets('keeps both edit fields focusable in edit mode', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(
              title: 'Test Item',
              subtitle: 'Test Author',
              isEditMode: true,
            ),
          ),
        );

        final fields = find.byType(EditableText);
        expect(fields, findsNWidgets(2));
        expect(
          tester.getSemantics(fields.first),
          isSemantics(isTextField: true),
        );
        expect(
          tester.getSemantics(fields.last),
          isSemantics(isTextField: true),
        );
        handle.dispose();
      });
    });

    group('progress bar', () {
      testWidgets('shows the strip when progress is non-null', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test Item', progress: 0.5)),
        );

        final fractionBox = tester.widget<FractionallySizedBox>(
          find.byType(FractionallySizedBox),
        );
        expect(fractionBox.widthFactor, 0.5);
      });

      testWidgets('shows no strip when progress is null', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Test Item')));

        expect(find.byType(FractionallySizedBox), findsNothing);
      });

      testWidgets('the strip height uses the progressBarStrip token', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test Item', progress: 0.5)),
        );

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Positioned &&
                widget.height == CarinaSpacing.progressBarStrip &&
                widget.bottom == 0,
          ),
          findsOneWidget,
        );
      });

      testWidgets('the fill uses the theme\'s primary colour', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test Item', progress: 0.5)),
        );

        final fill = tester.widget<Container>(
          find.descendant(
            of: find.byType(FractionallySizedBox),
            matching: find.byType(Container),
          ),
        );
        expect(fill.color, CarinaColorScheme.light.primary);
      });

      testWidgets('a solid scrim strip sits behind the progress bar', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test Item', progress: 0.5)),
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

      testWidgets('no scrim strip when progress is null', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Test Item')));

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.color == CarinaColorScheme.progressBarScrim,
          ),
          findsNothing,
        );
      });

      // The percentage's wording is the app's vocabulary: carina composes the
      // caller's sentence into its one label and invents nothing.
      testWidgets('the label carries the caller\'s progress sentence', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(
              title: 'Test Item',
              progress: 0.42,
              progressSemanticLabel: '42% read',
            ),
          ),
        );

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                (widget.properties.label?.contains('42% read') ?? false),
          ),
          findsOneWidget,
        );
      });

      testWidgets('no progress sentence when the caller passes none', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test Item', progress: 0.42)),
        );

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                (widget.properties.label?.contains('42') ?? false),
          ),
          findsNothing,
        );
      });
    });

    group('completed desaturation', () {
      testWidgets('a completed item\'s cover has a ColorFiltered ancestor', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Done', isCompleted: true)),
        );

        expect(find.byType(ColorFiltered), findsOneWidget);
      });

      testWidgets('a non-completed item has no ColorFiltered', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Active')));

        expect(find.byType(ColorFiltered), findsNothing);
      });

      testWidgets('desaturation uses the shared colour matrix', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Done', isCompleted: true)),
        );

        expect(
          tester.widget<ColorFiltered>(find.byType(ColorFiltered)).colorFilter,
          ItemTileCover.completedFilter,
        );
      });

      testWidgets('desaturation applies to the fallback surface too', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Done', isCompleted: true)),
        );

        expect(
          find.descendant(
            of: find.byType(ColorFiltered),
            matching: cardSurface,
          ),
          findsOneWidget,
        );
      });
    });

    group('edge cases', () {
      testWidgets('handles an empty subtitle string', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test Item', subtitle: '')),
        );

        expect(find.text(''), findsOneWidget);
      });

      testWidgets('handles special characters in the title', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test & Item: "Special" <Chars>')),
        );

        expect(find.text('Test & Item: "Special" <Chars>'), findsOneWidget);
      });

      testWidgets('handles special characters in the subtitle', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(
              title: 'Test Item',
              subtitle: 'Author & Co.: "Name" <Test>',
            ),
          ),
        );

        expect(find.text('Author & Co.: "Name" <Test>'), findsOneWidget);
      });
    });

    group('metadata strip', () {
      testWidgets('the kind chip renders its glyph with a live dot', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(
              title: 'Test Item',
              kind: audiobookKind,
              showsLiveDot: true,
            ),
          ),
        );

        final chip = find.widgetWithIcon(CarinaChip, Icons.headphones);
        expect(chip, findsOneWidget);
        expect(
          tester.widget<CarinaChip>(chip).variant,
          CarinaChipVariant.tintedPrimary,
        );
        expect(tester.widget<CarinaChip>(chip).liveDot, isTrue);
      });

      testWidgets('the kind chip renders without a live dot by default', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test Item', kind: audiobookKind)),
        );

        final chip = find.widgetWithIcon(CarinaChip, Icons.headphones);
        expect(chip, findsOneWidget);
        expect(tester.widget<CarinaChip>(chip).liveDot, isFalse);
      });

      testWidgets('the kind chip renders a second app\'s glyph', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(const CarinaItemTile(title: 'Test Item', kind: epubKind)),
        );

        expect(
          find.widgetWithIcon(CarinaChip, Icons.menu_book),
          findsOneWidget,
        );
      });

      testWidgets('no kind chip when kind is null', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Plain')));

        expect(find.byType(CarinaChip), findsNothing);
      });

      testWidgets('no kind chip when the kind carries no glyph', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(
              title: 'Plain',
              kind: ItemKind(id: 'note', displayName: 'Note'),
            ),
          ),
        );

        expect(find.byType(CarinaChip), findsNothing);
      });

      testWidgets('the badge chip renders in the strip, not over the cover', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(
              title: 'Test Item',
              badgeLabel: 'NL',
              badgeSemanticLabel: 'Dutch',
            ),
          ),
        );

        final chip = find.widgetWithText(CarinaChip, 'NL');
        expect(chip, findsOneWidget);
        expect(
          tester.widget<CarinaChip>(chip).variant,
          CarinaChipVariant.neutral,
        );
        expect(
          find.ancestor(of: chip, matching: find.byType(Positioned)),
          findsNothing,
        );
      });

      testWidgets('no badge chip when badgeLabel is null', (tester) async {
        await tester.pumpWidget(wrap(const CarinaItemTile(title: 'Plain')));

        expect(find.text('NL'), findsNothing);
      });

      testWidgets('composes kind and badge labels into the tile semantics', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            CarinaItemTile(
              title: 'Test Item',
              subtitle: 'Test Author',
              onTap: () {},
              kind: audiobookKind,
              showsLiveDot: true,
              kindSemanticLabel: 'Streaming audiobook',
              badgeLabel: 'NL',
              badgeSemanticLabel: 'Dutch',
            ),
          ),
        );

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label ==
                    'Test Item, Test Author, Streaming audiobook, Dutch' &&
                widget.properties.button == true,
          ),
          findsOneWidget,
        );
      });

      testWidgets('edit mode renders no metadata chips', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaItemTile(
              title: 'Test Item',
              isEditMode: true,
              kind: audiobookKind,
              badgeLabel: 'NL',
            ),
          ),
        );

        expect(find.byType(CarinaChip), findsNothing);
      });

      testWidgets('no RenderFlex overflow at 150px grid width', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: CarinaTheme.light(),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 150,
                  height: 150 / 0.42,
                  child: CarinaItemTile(
                    title:
                        'An Extremely Long Item Title That Would Wrap Several '
                        'Lines',
                    subtitle: 'A Very Long Subtitle That Keeps Going',
                    onTap: () {},
                    kind: audiobookKind,
                    showsLiveDot: true,
                    kindSemanticLabel: 'Streaming audiobook',
                    badgeLabel: 'NL',
                    badgeSemanticLabel: 'Dutch',
                  ),
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
      });
    });
  });
}
