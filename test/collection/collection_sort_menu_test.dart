// Ported from fablum's `test/features/home/widgets/general_menu_test.dart`: 5
// of its 17 cases — the sort-options rendering case and the four sort
// interactions. The other 12 cover the dark-mode switch, the premium row and
// the help row, none of which carina ships, and stay in fablum.
import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final dateAdded = CollectionSortField(
    id: 'dateAdded',
    label: (_) => 'Date Added',
  );
  final title = CollectionSortField(
    id: 'title',
    label: (_) => 'Title',
    defaultDirection: SortDirection.ascending,
  );
  final lastOpened = CollectionSortField(
    id: 'lastOpened',
    label: (_) => 'Last Opened',
    directionLocked: true,
  );
  final fields = [dateAdded, title, lastOpened];

  group('CollectionSortMenu', () {
    late VoidCallback dismiss;

    // The donor asserted the resolved direction, which its menu computed
    // inline. Carina's menu reports the field and the spec resolves it, so the
    // case resolves it here and asserts the same pair.
    Future<CollectionSortSpec?> openAndTap(
      WidgetTester tester,
      String rowLabel, {
      required CollectionSortSpec current,
    }) async {
      CollectionSortSpec? resolved;
      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    dismiss = CollectionSortMenu.show(
                      context: context,
                      buttonPosition: const Rect.fromLTWH(300, 50, 44, 44),
                      fields: fields,
                      current: current,
                      onSelected: (field) => resolved = current.select(field),
                    );
                  },
                  child: const Text('Show Menu'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Show Menu'));
      await tester.pumpAndSettle();

      if (rowLabel.isEmpty) return null;

      await tester.tap(find.text(rowLabel));
      await tester.pumpAndSettle();
      return resolved;
    }

    testWidgets('renders every declared sort field', (tester) async {
      await openAndTap(
        tester,
        '',
        current: CollectionSortSpec(dateAdded, SortDirection.descending),
      );

      expect(find.text('Date Added'), findsOneWidget);
      expect(find.text('Title'), findsOneWidget);
      expect(find.text('Last Opened'), findsOneWidget);
    });

    testWidgets('a different field resolves to its default direction', (
      tester,
    ) async {
      final resolved = await openAndTap(
        tester,
        'Title',
        current: CollectionSortSpec(dateAdded, SortDirection.descending),
      );

      expect(resolved!.field, title);
      expect(resolved.direction, SortDirection.ascending);
    });

    testWidgets('the field in force resolves to the toggled direction', (
      tester,
    ) async {
      final resolved = await openAndTap(
        tester,
        'Date Added',
        current: CollectionSortSpec(dateAdded, SortDirection.descending),
      );

      expect(resolved!.field, dateAdded);
      expect(resolved.direction, SortDirection.ascending);
    });

    testWidgets('a direction-locked field always resolves to its default', (
      tester,
    ) async {
      final resolved = await openAndTap(
        tester,
        'Last Opened',
        current: CollectionSortSpec(dateAdded, SortDirection.ascending),
      );

      expect(resolved!.field, lastOpened);
      expect(resolved.direction, SortDirection.descending);
    });

    testWidgets('the field in force carries the check', (tester) async {
      await openAndTap(
        tester,
        '',
        current: CollectionSortSpec(title, SortDirection.ascending),
      );

      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    // No donor: the donor's menu was Material's `showMenu`. Carina's rides on
    // the design system's own anchored card, and the caller holds its dismiss.
    testWidgets('renders inside a CarinaFilterMenu the caller can dismiss', (
      tester,
    ) async {
      await openAndTap(
        tester,
        '',
        current: CollectionSortSpec(dateAdded, SortDirection.descending),
      );
      expect(find.byType(CarinaFilterMenu), findsOneWidget);

      dismiss();
      await tester.pumpAndSettle();

      expect(find.byType(CarinaFilterMenu), findsNothing);
    });

    // No donor: the donor hard-coded `field != SortField.lastOpened`.
    testWidgets('a direction-locked field renders no glyph', (tester) async {
      await openAndTap(
        tester,
        '',
        current: CollectionSortSpec(dateAdded, SortDirection.descending),
      );

      // One glyph per unlocked field: the two that offer a direction.
      expect(
        find.textContaining(RegExp('[↑↓]')),
        findsNWidgets(fields.where((field) => !field.directionLocked).length),
      );
    });
  });
}
