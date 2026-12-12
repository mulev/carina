// The chip row's layout half, ported from the same donor suite as
// `collection_filter_chips_test.dart`:
// `fablum/test/features/home/widgets/library_genre_chips_test.dart`.
//
// Split from its sibling because every case here needs the same fixture — a
// dimension wide enough to overflow the viewport, and a settled frame for the
// overflow notification to land in. The rendering and selection cases need
// neither. Same seam as `carina_item_tile_layout_test.dart`.
import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/filter_flavours.dart';

void main() {
  const everyFlavour = Flavour.values;
  const twoFlavours = [Flavour.fiction, Flavour.science];

  CollectionFilterDimension<Flavour> dimension({
    required List<Flavour> values,
    Flavour? selected,
    ValueChanged<Flavour?>? onSelected,
  }) => CollectionFilterDimension<Flavour>(
    id: 'flavour',
    values: values,
    valueLabel: flavourLabel,
    selected: selected,
    onSelected: onSelected ?? (_) {},
  );

  Widget wrap(Widget child) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(body: child),
  );

  group('CollectionFilterChips layout', () {
    testWidgets('the all chip scrolls with the rest while they fit', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          CollectionFilterChips<Flavour>(
            dimension: dimension(values: twoFlavours),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byKey(CollectionFilterChips.allChipKey),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the all chip pins itself once the row overflows', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          CollectionFilterChips<Flavour>(
            dimension: dimension(values: everyFlavour),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byKey(CollectionFilterChips.allChipKey),
        ),
        findsNothing,
      );
    });

    testWidgets('the pinned all chip still clears the filter', (tester) async {
      Flavour? selected = Flavour.fiction;
      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (context, setState) => CollectionFilterChips<Flavour>(
              dimension: dimension(
                values: everyFlavour,
                selected: selected,
                onSelected: (value) => setState(() => selected = value),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(CollectionFilterChips.allChipKey));
      await tester.pump();

      expect(selected, isNull);
    });

    testWidgets('the row scrolls horizontally', (tester) async {
      await tester.pumpWidget(
        wrap(
          CollectionFilterChips<Flavour>(
            dimension: dimension(values: twoFlavours),
          ),
        ),
      );

      expect(
        tester
            .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
            .scrollDirection,
        Axis.horizontal,
      );
    });

    testWidgets('selecting a value scrolls its chip into view', (tester) async {
      Flavour? selected;
      late StateSetter outer;
      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (context, setState) {
              outer = setState;
              return CollectionFilterChips<Flavour>(
                dimension: dimension(
                  values: List.of(everyFlavour),
                  selected: selected,
                  onSelected: (value) => setState(() => selected = value),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.pixels, 0);

      outer(() => selected = Flavour.youngAdult);
      await tester.pumpAndSettle();

      expect(scrollable.position.pixels, greaterThan(0));
    });

    testWidgets('selecting the all chip scrolls back to the start', (
      tester,
    ) async {
      Flavour? selected;
      late StateSetter outer;
      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (context, setState) {
              outer = setState;
              return CollectionFilterChips<Flavour>(
                dimension: dimension(
                  values: List.of(everyFlavour),
                  selected: selected,
                  onSelected: (value) => setState(() => selected = value),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      outer(() => selected = Flavour.youngAdult);
      await tester.pumpAndSettle();

      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.pixels, greaterThan(0));

      outer(() => selected = null);
      await tester.pumpAndSettle();

      expect(scrollable.position.pixels, 0);
    });

    testWidgets('an equal value list preserves the scroll offset', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          CollectionFilterChips<Flavour>(
            dimension: dimension(values: List.of(everyFlavour)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(-200, 0),
      );
      await tester.pump();

      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final before = scrollable.position.pixels;
      expect(before, greaterThan(0));

      await tester.pumpWidget(
        wrap(
          CollectionFilterChips<Flavour>(
            dimension: dimension(
              values: List.of(everyFlavour),
              selected: everyFlavour.first,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(scrollable.position.pixels, before);
    });

    testWidgets('an equal value list preserves the pin', (tester) async {
      await tester.pumpWidget(
        wrap(
          CollectionFilterChips<Flavour>(
            dimension: dimension(values: List.of(everyFlavour)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final pinned = find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.byKey(CollectionFilterChips.allChipKey),
      );
      expect(pinned, findsNothing);

      await tester.pumpWidget(
        wrap(
          CollectionFilterChips<Flavour>(
            dimension: dimension(
              values: List.of(everyFlavour),
              selected: everyFlavour.first,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(pinned, findsNothing);
    });

    testWidgets('a shorter value list releases the pin', (tester) async {
      await tester.pumpWidget(
        wrap(
          CollectionFilterChips<Flavour>(
            dimension: dimension(values: List.of(everyFlavour)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        wrap(
          CollectionFilterChips<Flavour>(
            dimension: dimension(values: twoFlavours),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(SingleChildScrollView),
          matching: find.byKey(CollectionFilterChips.allChipKey),
        ),
        findsOneWidget,
      );
    });
  });
}
