// Ported from fablum's
// `test/features/home/widgets/genre_picker_sheet_test.dart`, all 13 cases.
// "shows 22 genres" becomes "shows every value the dimension declares", and
// the donor's `uncategorized` exclusion becomes what it always was: a list the
// app chose, not a rule the sheet enforces.
import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/filter_flavours.dart';

void main() {
  // Every value but one, so the case that proves the sheet shows only what it
  // was given has something to miss.
  final declared = Flavour.values
      .where((value) => value != Flavour.technology)
      .toList();

  Widget sheet({
    Set<Flavour> initialSelection = const {},
    ValueChanged<List<Flavour>>? onConfirmed,
  }) => CollectionFilterSheet<Flavour>(
    scrollController: ScrollController(),
    dimension: CollectionFilterDimension<Flavour>(
      id: 'flavour',
      values: declared,
      valueLabel: flavourLabel,
      selected: null,
      onSelected: (_) {},
    ),
    title: 'Assign flavour',
    confirmLabel: 'Done',
    initialSelection: initialSelection,
    onConfirmed: onConfirmed ?? (_) {},
  );

  Future<void> pumpPlain(WidgetTester tester, Widget child) =>
      tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Scaffold(body: child),
        ),
      );

  // Pumps the sheet inside a route so its own `Navigator.pop` has somewhere
  // to pop to.
  Future<void> pumpRouted(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => Scaffold(body: child)),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  group('CollectionFilterSheet', () {
    group('value list rendering', () {
      testWidgets('values are listed in alphabetical order by label', (
        tester,
      ) async {
        await pumpPlain(tester, sheet());

        expect(
          tester.getTopLeft(find.text('Adventure')).dy,
          lessThan(tester.getTopLeft(find.text('Fiction')).dy),
        );
      });

      testWidgets('shows every value the dimension declares', (tester) async {
        await pumpPlain(tester, sheet());

        // Spot-checked from the top of the alphabetical list, which is what
        // fits the test viewport without scrolling.
        expect(find.text('Adventure'), findsOneWidget);
        expect(find.text('Fiction'), findsOneWidget);
        expect(find.text('History'), findsOneWidget);
        expect(find.text('Mystery'), findsOneWidget);
        expect(find.text('Non-Fiction'), findsOneWidget);
      });

      testWidgets('a value the dimension withheld is not offered', (
        tester,
      ) async {
        await pumpPlain(tester, sheet());

        expect(find.text('Technology'), findsNothing);
      });

      testWidgets('the labels are the ones the app supplied', (tester) async {
        await pumpPlain(tester, sheet());

        expect(find.text('Biography'), findsOneWidget);
        expect(find.text('Horror'), findsOneWidget);
        expect(find.text('Non-Fiction'), findsOneWidget);
      });
    });

    group('selection state', () {
      testWidgets('a pre-selected value shows a checkmark', (tester) async {
        await pumpPlain(
          tester,
          sheet(initialSelection: const {Flavour.fiction}),
        );

        expect(find.byIcon(Icons.check), findsOneWidget);
      });

      testWidgets('no checkmark when nothing is selected', (tester) async {
        await pumpPlain(tester, sheet());

        expect(find.byIcon(Icons.check), findsNothing);
      });

      testWidgets('two pre-selected values show two checkmarks', (
        tester,
      ) async {
        await pumpPlain(
          tester,
          sheet(initialSelection: const {Flavour.fiction, Flavour.mystery}),
        );

        expect(find.byIcon(Icons.check), findsNWidgets(2));
      });

      testWidgets('tapping an unselected value adds its checkmark', (
        tester,
      ) async {
        await pumpPlain(tester, sheet());
        expect(find.byIcon(Icons.check), findsNothing);

        await tester.tap(find.text('Fantasy'));
        await tester.pump();

        expect(find.byIcon(Icons.check), findsOneWidget);
      });

      testWidgets('tapping a selected value removes its checkmark', (
        tester,
      ) async {
        await pumpPlain(
          tester,
          sheet(initialSelection: const {Flavour.fantasy}),
        );
        expect(find.byIcon(Icons.check), findsOneWidget);

        await tester.tap(find.text('Fantasy'));
        await tester.pump();

        expect(find.byIcon(Icons.check), findsNothing);
      });
    });

    group('confirm', () {
      testWidgets('the confirm action is always present', (tester) async {
        await pumpPlain(tester, sheet());

        expect(find.text('Done'), findsOneWidget);
      });

      testWidgets('confirming reports every value picked', (tester) async {
        List<Flavour>? confirmed;
        await pumpRouted(
          tester,
          sheet(onConfirmed: (values) => confirmed = values),
        );

        await tester.tap(find.text('Fantasy'));
        await tester.pump();
        await tester.tap(find.text('Mystery'));
        await tester.pump();
        await tester.tap(find.text('Done'));
        await tester.pump();

        expect(confirmed, containsAll([Flavour.fantasy, Flavour.mystery]));
        expect(confirmed, hasLength(2));
      });

      testWidgets('confirming nothing reports an empty list', (tester) async {
        List<Flavour>? confirmed;
        await pumpRouted(
          tester,
          sheet(onConfirmed: (values) => confirmed = values),
        );

        await tester.tap(find.text('Done'));
        await tester.pump();

        expect(confirmed, isEmpty);
      });

      testWidgets('confirming passes an untouched selection through', (
        tester,
      ) async {
        List<Flavour>? confirmed;
        await pumpRouted(
          tester,
          sheet(
            initialSelection: const {Flavour.fiction},
            onConfirmed: (values) => confirmed = values,
          ),
        );

        await tester.tap(find.text('Done'));
        await tester.pump();

        expect(confirmed, [Flavour.fiction]);
      });
    });
  });
}
