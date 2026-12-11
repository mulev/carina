// Ported from fablum's `test/features/home/models/sort_option_test.dart`:
// 14 of its 20 cases. The 6 `sqlOrderBy` cases stay in fablum, where the SQL
// they assert on still lives — carina ships no columns.
import 'package:carina/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The four dimensions fablum declares, as an app hands them over. The donor
  // held these as enum values with hard-coded English; here the app owns both
  // the list and the wording.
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
  final progress = CollectionSortField(
    id: 'progress',
    label: (_) => 'Progress',
  );
  final fields = [dateAdded, title, lastOpened, progress];

  Future<BuildContext> pumpContext(WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          captured = context;
          return const SizedBox();
        },
      ),
    );
    return captured;
  }

  group('CollectionSortField', () {
    group('label', () {
      testWidgets('resolves the dateAdded wording', (tester) async {
        expect(dateAdded.label(await pumpContext(tester)), 'Date Added');
      });

      testWidgets('resolves the title wording', (tester) async {
        expect(title.label(await pumpContext(tester)), 'Title');
      });

      testWidgets('resolves the lastOpened wording', (tester) async {
        expect(lastOpened.label(await pumpContext(tester)), 'Last Opened');
      });

      testWidgets('resolves the progress wording', (tester) async {
        expect(progress.label(await pumpContext(tester)), 'Progress');
      });
    });

    group('defaultDirection', () {
      test('dateAdded defaults to descending (newest first)', () {
        expect(dateAdded.defaultDirection, SortDirection.descending);
      });

      test('title defaults to ascending (A-Z)', () {
        expect(title.defaultDirection, SortDirection.ascending);
      });

      test('lastOpened defaults to descending (most recent first)', () {
        expect(lastOpened.defaultDirection, SortDirection.descending);
      });

      test('progress defaults to descending (highest first)', () {
        expect(progress.defaultDirection, SortDirection.descending);
      });
    });

    group('declared fields', () {
      test('a collection declares exactly the fields it listed', () {
        expect(fields, hasLength(4));
      });

      test('each declared field keeps its own id', () {
        expect(fields.map((field) => field.id), [
          'dateAdded',
          'title',
          'lastOpened',
          'progress',
        ]);
      });
    });
  });

  group('SortDirection', () {
    group('glyph', () {
      test('ascending returns up arrow', () {
        expect(SortDirection.ascending.glyph, '↑');
      });

      test('descending returns down arrow', () {
        expect(SortDirection.descending.glyph, '↓');
      });
    });

    group('toggled', () {
      test('ascending toggles to descending', () {
        expect(SortDirection.ascending.toggled, SortDirection.descending);
      });

      test('descending toggles to ascending', () {
        expect(SortDirection.descending.toggled, SortDirection.ascending);
      });
    });
  });

  // No donor: the donor resolved a selection inline inside `GeneralMenu.show`,
  // where nothing could reach it. Carina's spec owns the rule, so it is
  // assertable without opening a menu.
  group('CollectionSortSpec.select', () {
    test('the field already in force toggles its direction', () {
      final spec = CollectionSortSpec(dateAdded, SortDirection.descending);

      final next = spec.select(dateAdded);

      expect(next.field.id, 'dateAdded');
      expect(next.direction, SortDirection.ascending);
    });

    test('a new field takes its own default direction', () {
      final spec = CollectionSortSpec(dateAdded, SortDirection.descending);

      final next = spec.select(title);

      expect(next.field.id, 'title');
      expect(next.direction, SortDirection.ascending);
    });

    test('a direction-locked field pins to its default', () {
      final spec = CollectionSortSpec(lastOpened, SortDirection.descending);

      final next = spec.select(lastOpened);

      expect(next.field.id, 'lastOpened');
      expect(next.direction, SortDirection.descending);
    });
  });
}
