// Ported from fablum's
// `test/features/home/widgets/library_genre_chips_test.dart`. `BookGenre`
// becomes `Flavour` from the test helpers, and the donor's
// `displayName(l10n)` becomes the dimension's own `valueLabel` — so the row
// stays locale-correct without carina knowing what it is sorting.
import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/filter_flavours.dart';

void main() {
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

  // The Dutch case needs Material's own Dutch strings: a `MaterialApp` with
  // only its default delegates supports English and nothing else.
  Widget wrap(Widget child, {Locale? locale}) => MaterialApp(
    theme: CarinaTheme.light(),
    locale: locale,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('en'), Locale('nl')],
    home: Scaffold(body: child),
  );

  group('CollectionFilterChips', () {
    group('a dimension with no values', () {
      testWidgets('renders no chip row at all', (tester) async {
        await tester.pumpWidget(
          wrap(
            CollectionFilterChips<Flavour>(
              dimension: dimension(values: const []),
            ),
          ),
        );

        expect(find.byType(SingleChildScrollView), findsNothing);
        expect(find.byKey(CollectionFilterChips.allChipKey), findsNothing);
      });

      // No donor: fablum's row was only ever built once genres existed.
      testWidgets('takes up no space', (tester) async {
        await tester.pumpWidget(
          wrap(
            Align(
              alignment: Alignment.topLeft,
              child: CollectionFilterChips<Flavour>(
                dimension: dimension(values: const []),
              ),
            ),
          ),
        );

        expect(
          tester.getSize(find.byType(CollectionFilterChips<Flavour>)),
          Size.zero,
        );
      });
    });

    group('a dimension with values', () {
      testWidgets('renders a chip row', (tester) async {
        await tester.pumpWidget(
          wrap(
            CollectionFilterChips<Flavour>(
              dimension: dimension(values: twoFlavours),
            ),
          ),
        );

        expect(find.byType(SingleChildScrollView), findsOneWidget);
      });

      testWidgets('the all chip comes first', (tester) async {
        await tester.pumpWidget(
          wrap(
            CollectionFilterChips<Flavour>(
              dimension: dimension(values: twoFlavours),
            ),
          ),
        );

        expect(find.text('All'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('All')).dx,
          lessThan(tester.getTopLeft(find.text('Fiction')).dx),
        );
      });

      testWidgets('the all chip is selected when nothing is filtered on', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            CollectionFilterChips<Flavour>(
              dimension: dimension(values: twoFlavours),
            ),
          ),
        );

        final chip = find.byKey(CollectionFilterChips.allChipKey);
        final container = tester.widget<Container>(
          find.descendant(of: chip, matching: find.byType(Container)).first,
        );

        expect(
          (container.decoration! as BoxDecoration).color,
          CarinaTheme.light().extension<CarinaColorScheme>()!.primary,
        );
      });

      testWidgets('a value chip carries the wording the app supplied', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            CollectionFilterChips<Flavour>(
              dimension: dimension(values: twoFlavours),
            ),
          ),
        );

        expect(find.text('Fiction'), findsOneWidget);
        expect(find.text('Science'), findsOneWidget);
      });

      testWidgets('tapping the all chip clears the filter', (tester) async {
        Flavour? selected = Flavour.fiction;
        await tester.pumpWidget(
          wrap(
            CollectionFilterChips<Flavour>(
              dimension: dimension(
                values: twoFlavours,
                selected: Flavour.fiction,
                onSelected: (value) => selected = value,
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(CollectionFilterChips.allChipKey));
        await tester.pump();

        expect(selected, isNull);
      });

      testWidgets('tapping a value chip reports that value', (tester) async {
        Flavour? selected;
        await tester.pumpWidget(
          wrap(
            CollectionFilterChips<Flavour>(
              dimension: dimension(
                values: twoFlavours,
                onSelected: (value) => selected = value,
              ),
            ),
          ),
        );

        await tester.tap(find.text('Fiction'));
        await tester.pump();

        expect(selected, Flavour.fiction);
      });

      testWidgets('chips render in alphabetical order by label', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            CollectionFilterChips<Flavour>(
              dimension: dimension(
                values: const [
                  Flavour.mystery,
                  Flavour.adventure,
                  Flavour.fiction,
                ],
              ),
            ),
          ),
        );

        final adventure = tester.getTopLeft(find.text('Adventure')).dx;
        final fiction = tester.getTopLeft(find.text('Fiction')).dx;
        final mystery = tester.getTopLeft(find.text('Mystery')).dx;

        expect(adventure, lessThan(fiction));
        expect(fiction, lessThan(mystery));
      });

      testWidgets('a locale change refreshes labels and their order', (
        tester,
      ) async {
        const values = [Flavour.business, Flavour.children];

        await tester.pumpWidget(
          wrap(
            CollectionFilterChips<Flavour>(
              dimension: dimension(values: values),
            ),
            locale: const Locale('en'),
          ),
        );

        expect(
          tester.getTopLeft(find.text('Business')).dx,
          lessThan(tester.getTopLeft(find.text('Children')).dx),
        );

        await tester.pumpWidget(
          wrap(
            CollectionFilterChips<Flavour>(
              dimension: dimension(values: values),
            ),
            locale: const Locale('nl'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kinderboeken'), findsOneWidget);
        expect(find.text('Zakelijk'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Kinderboeken')).dx,
          lessThan(tester.getTopLeft(find.text('Zakelijk')).dx),
        );
      });
    });
  });
}
