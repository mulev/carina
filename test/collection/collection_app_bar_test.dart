// Ported from fablum's `test/features/home/widgets/library_app_bar_test.dart`,
// all 15 cases. "Delete All" and "Done" are supplied by the test as selection
// slots rather than asserted as copy: they are fablum's words for it, and the
// donor's own bar is the only thing that knew them.
import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CollectionAppBar', () {
    late CollectionSearchController search;
    late CollectionSortController sort;

    setUp(() {
      search = CollectionSearchController();
      sort = CollectionSortController(
        fields: [
          CollectionSortField(id: 'dateAdded', label: (_) => 'Date Added'),
          CollectionSortField(
            id: 'title',
            label: (_) => 'Title',
            defaultDirection: SortDirection.ascending,
          ),
        ],
      );
    });

    tearDown(() {
      search.dispose();
      sort.dispose();
    });

    Future<void> pumpBar(
      WidgetTester tester, {
      bool selectionMode = false,
      VoidCallback? onDeleteAll,
      VoidCallback? onDone,
      ValueChanged<CollectionSortField>? onSortSelected,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          appBar: CollectionAppBar(
            search: search,
            sort: sort,
            onSortSelected: onSortSelected ?? (_) {},
            selectionMode: selectionMode,
            selectionLeading: CarinaButton.destructive(
              label: 'Delete All',
              onPressed: onDeleteAll,
            ),
            selectionTrailing: CarinaButton.text(
              label: 'Done',
              onPressed: onDone ?? () {},
            ),
          ),
          body: const SizedBox(),
        ),
      ),
    );

    group('rendering', () {
      testWidgets('renders an AppBar in browse mode', (tester) async {
        await pumpBar(tester);

        expect(find.byType(AppBar), findsOneWidget);
      });

      testWidgets('shows the sort button and no selection slots', (
        tester,
      ) async {
        await pumpBar(tester);

        expect(find.byIcon(Icons.tune), findsOneWidget);
        expect(find.text('Done'), findsNothing);
        expect(find.text('Delete All'), findsNothing);
      });

      testWidgets('shows the trailing slot in selection mode', (tester) async {
        await pumpBar(tester, selectionMode: true);

        expect(find.text('Done'), findsOneWidget);
      });

      testWidgets('shows the leading slot in selection mode', (tester) async {
        await pumpBar(tester, selectionMode: true, onDeleteAll: () {});

        expect(find.text('Delete All'), findsOneWidget);
      });

      testWidgets('the leading slot renders what it was given', (tester) async {
        await pumpBar(tester, selectionMode: true, onDeleteAll: () {});

        expect(find.text('Delete All'), findsOneWidget);
        expect(find.byType(TextButton), findsWidgets);
      });

      testWidgets('the trailing slot renders what it was given', (
        tester,
      ) async {
        await pumpBar(tester, selectionMode: true);

        expect(find.text('Done'), findsOneWidget);
        expect(find.byType(TextButton), findsWidgets);
      });

      testWidgets('the AppBar has no elevation', (tester) async {
        await pumpBar(tester);

        expect(tester.widget<AppBar>(find.byType(AppBar)).elevation, 0);
      });

      testWidgets('hides the sort button in selection mode', (tester) async {
        await pumpBar(tester, selectionMode: true);

        expect(find.byIcon(Icons.tune), findsNothing);
      });
    });

    group('interactions', () {
      testWidgets('the trailing slot runs its own callback', (tester) async {
        var done = false;
        await pumpBar(tester, selectionMode: true, onDone: () => done = true);

        await tester.tap(find.text('Done'));
        await tester.pump();

        expect(done, isTrue);
      });

      testWidgets('the leading slot runs its own callback', (tester) async {
        var deleted = false;
        await pumpBar(
          tester,
          selectionMode: true,
          onDeleteAll: () => deleted = true,
        );

        await tester.tap(find.text('Delete All'));
        await tester.pump();

        expect(deleted, isTrue);
      });

      testWidgets('a slot with no callback does not crash when tapped', (
        tester,
      ) async {
        await pumpBar(tester, selectionMode: true);

        await tester.tap(find.text('Delete All'));
        await tester.pump();

        expect(find.text('Delete All'), findsOneWidget);
      });

      testWidgets('the sort button opens the sort menu', (tester) async {
        await pumpBar(tester);

        await tester.tap(find.byIcon(Icons.tune));
        await tester.pumpAndSettle();

        expect(find.text('Date Added'), findsOneWidget);
        expect(find.text('Title'), findsOneWidget);
      });
    });

    group('PreferredSizeWidget implementation', () {
      testWidgets('preferredSize is the standard toolbar height', (
        tester,
      ) async {
        await pumpBar(tester);

        final bar = tester.widget<CollectionAppBar>(
          find.byType(CollectionAppBar),
        );

        expect(bar.preferredSize.height, kToolbarHeight);
      });
    });

    group('layout', () {
      testWidgets('the leading slot sits left of the trailing slot', (
        tester,
      ) async {
        await pumpBar(tester, selectionMode: true, onDeleteAll: () {});

        final leading = tester.getCenter(find.text('Delete All'));
        final trailing = tester.getCenter(find.text('Done'));

        expect(leading.dx, lessThan(trailing.dx));
      });

      testWidgets('the two slots are spaced apart', (tester) async {
        await pumpBar(tester, selectionMode: true, onDeleteAll: () {});

        final leading = tester.getCenter(find.text('Delete All'));
        final trailing = tester.getCenter(find.text('Done'));

        expect(trailing.dx - leading.dx, greaterThan(100));
      });
    });
  });
}
