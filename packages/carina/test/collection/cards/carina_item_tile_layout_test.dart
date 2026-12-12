import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/donor_item_kinds.dart';

void main() {
  // The two tile widths a shelf actually hands out: 156dp on a 360dp Android
  // (2 columns) and ~110dp on a 393dp iPhone (3 columns).
  const androidTile = 156.0;
  const iphoneTile = 109.67;

  Widget wrap(Widget child, {TextScaler scaler = TextScaler.noScaling}) =>
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: scaler),
            child: Scaffold(body: Center(child: child)),
          ),
        ),
      );

  /// The box a collection hands a tile: cover + strip, nothing more. Built
  /// below the [MediaQuery] override so the strip is measured at the test's
  /// scale.
  Widget tile(double width, Widget card, {bool isEditMode = false}) => Builder(
    builder: (context) => SizedBox(
      width: width,
      height:
          width / CarinaItemTile.coverAspectRatio +
          CarinaItemTile.stripHeight(context, isEditMode: isEditMode),
      child: card,
    ),
  );

  Widget card(
    String title, {
    String subtitle = 'Test Author',
    bool isEditMode = false,
    bool withChips = true,
  }) => CarinaItemTile(
    title: title,
    subtitle: subtitle,
    isEditMode: isEditMode,
    showDeleteButton: isEditMode,
    kind: withChips ? epubKind : null,
    badgeLabel: withChips ? 'NL' : null,
  );

  Rect cardRect(WidgetTester tester) =>
      tester.getRect(find.byType(CarinaItemTile));

  group('CarinaItemTile strip layout', () {
    testWidgets('156dp tile packs the subtitle under the title', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(tile(androidTile, card('Dune'))));

      final title = tester.getRect(find.text('Dune'));
      final subtitle = tester.getRect(find.text('Test Author'));
      expect(subtitle.top - title.bottom, lessThanOrEqualTo(1));
      // A one-line title must not stretch across the two lines the strip
      // reserves: that stretch is the gap, and it is what an Expanded title
      // box would reintroduce while leaving the assertion above green.
      expect(
        title.height,
        closeTo(
          CarinaTypography.fixedLineHeightOf(
            CarinaTypography.subheadline,
            TextScaler.noScaling,
          ),
          0.5,
        ),
      );
    });

    testWidgets('110dp tile packs the subtitle under the title', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(tile(iphoneTile, card('The Left Hand of Darkness'))),
      );

      // Two lines at this width, which is what the strip reserves.
      final title = tester.getRect(find.text('The Left Hand of Darkness'));
      final subtitle = tester.getRect(find.text('Test Author'));
      expect(subtitle.top - title.bottom, lessThanOrEqualTo(1));
    });

    testWidgets('no dead band under the subtitle', (tester) async {
      // A title that fills both reserved lines: the cell is then exactly the
      // tile's content, so the space the gap used to hold is gone, not moved.
      await tester.pumpWidget(
        wrap(tile(androidTile, card('The Long Way to a Small Angry Planet'))),
      );

      final subtitle = tester.getRect(find.text('Test Author'));
      expect(cardRect(tester).bottom - subtitle.bottom, lessThanOrEqualTo(1));
    });

    testWidgets('strip absorbs a large text scale', (tester) async {
      await tester.pumpWidget(
        wrap(
          tile(androidTile, card('Dune')),
          scaler: const TextScaler.linear(2),
        ),
      );

      final title = tester.getRect(find.text('Dune'));
      final subtitle = tester.getRect(find.text('Test Author'));
      expect(subtitle.top - title.bottom, lessThanOrEqualTo(1));
    });

    testWidgets('title still truncates to two lines', (tester) async {
      const long =
          'A Very Long Item Title That Cannot Possibly Fit Inside Two Lines '
          'Of A Narrow Collection Tile No Matter How Hard It Tries';

      await tester.pumpWidget(wrap(tile(iphoneTile, card(long))));

      final title = tester.getRect(find.text(long));
      // Clamped to the two lines the strip reserves, not grown past them.
      expect(
        title.height,
        closeTo(
          CarinaTypography.fixedLineHeightOf(
                CarinaTypography.subheadline,
                TextScaler.noScaling,
              ) *
              2,
          0.5,
        ),
      );
      expect(title.bottom, lessThanOrEqualTo(cardRect(tester).bottom));
    });

    testWidgets('edit mode packs the fields', (tester) async {
      await tester.pumpWidget(
        wrap(
          tile(androidTile, card('Dune', isEditMode: true), isEditMode: true),
        ),
      );

      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(2));
      final titleField = tester.getRect(fields.at(0));
      final subtitleField = tester.getRect(fields.at(1));
      expect(subtitleField.top - titleField.bottom, lessThanOrEqualTo(1));
    });

    testWidgets('edit mode leaves no dead band', (tester) async {
      // A title that fills both reserved lines, so the cell holds exactly what
      // the edit-mode strip promised — including the delete badge's inset.
      await tester.pumpWidget(
        wrap(
          tile(
            androidTile,
            card('The Long Way to a Small Angry Planet', isEditMode: true),
            isEditMode: true,
          ),
        ),
      );

      final subtitleField = tester.getRect(find.byType(TextField).at(1));
      expect(
        cardRect(tester).bottom - subtitleField.bottom,
        lessThanOrEqualTo(1.5),
      );
    });

    testWidgets('skeleton bars line up with the tile beside it', (
      tester,
    ) async {
      // A download placeholder takes a cell in the same row as real items, so
      // its bars have to sit where their title and subtitle sit.
      await tester.pumpWidget(
        wrap(
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tile(androidTile, card('Dune')),
              tile(
                androidTile,
                const CarinaSkeletonCard(
                  coverAspectRatio: CarinaItemTile.coverAspectRatio,
                  loadingLabel: 'Loading',
                  showSpinner: false,
                ),
              ),
            ],
          ),
        ),
      );

      // The two placeholder bars, top to bottom: the cover's container has no
      // tight height, so this reads the strip's own children.
      final bars = find.descendant(
        of: find.byType(CarinaSkeletonCard),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              (widget.constraints?.hasTightHeight ?? false),
        ),
      );
      expect(bars, findsNWidgets(2));
      final titleBar = tester.getRect(bars.at(0));
      final subtitleBar = tester.getRect(bars.at(1));
      expect(subtitleBar.top - titleBar.bottom, lessThanOrEqualTo(1));
      expect(titleBar.top, closeTo(tester.getRect(find.text('Dune')).top, 1));
    });
  });
}
