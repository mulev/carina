import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(PreferredSizeWidget bar) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(appBar: bar, body: const SizedBox()),
  );

  MaterialLocalizations stringsOf(WidgetTester tester) =>
      MaterialLocalizations.of(tester.element(find.byType(CarinaAppBar)));

  group('CarinaAppBar', () {
    test('every constructor reserves one toolbar of height', () {
      const standard = CarinaAppBar(title: 'Library');
      final search = CarinaAppBar.withSearch(
        onSearchChanged: (_) {},
        onSearchToggle: () {},
        isSearchActive: false,
      );
      const action = CarinaAppBar.action(
        leadingAction: Text('Cancel'),
        trailingAction: Text('Delete'),
      );

      expect(standard.preferredSize, const Size.fromHeight(kToolbarHeight));
      expect(search.preferredSize, const Size.fromHeight(kToolbarHeight));
      expect(action.preferredSize, const Size.fromHeight(kToolbarHeight));
    });

    group('standard mode', () {
      testWidgets('renders the title above the subtitle', (tester) async {
        await tester.pumpWidget(
          wrap(const CarinaAppBar(title: 'Library', subtitle: '42 items')),
        );

        expect(find.text('Library'), findsOneWidget);
        expect(
          tester.getCenter(find.text('Library')).dy,
          lessThan(tester.getCenter(find.text('42 items')).dy),
        );
      });

      testWidgets('renders the title alone when there is no subtitle', (
        tester,
      ) async {
        await tester.pumpWidget(wrap(const CarinaAppBar(title: 'Library')));

        expect(find.text('Library'), findsOneWidget);
        expect(
          find.descendant(of: find.byType(AppBar), matching: find.byType(Text)),
          findsOneWidget,
        );
      });

      testWidgets('prefers titleWidget over title and subtitle', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaAppBar(
              title: 'Library',
              subtitle: '42 items',
              titleWidget: Text('Custom'),
            ),
          ),
        );

        expect(find.text('Custom'), findsOneWidget);
        expect(find.text('Library'), findsNothing);
        expect(find.text('42 items'), findsNothing);
      });

      testWidgets('forwards its chrome to the underlying AppBar', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            const CarinaAppBar(
              title: 'Library',
              leading: Icon(Icons.arrow_back),
              leadingWidth: 72,
              actions: [Icon(Icons.more_horiz)],
              automaticallyImplyLeading: false,
              centerTitle: true,
            ),
          ),
        );

        final bar = tester.widget<AppBar>(find.byType(AppBar));
        expect(bar.leading, isA<Icon>());
        expect(bar.leadingWidth, 72);
        expect(bar.actions, hasLength(1));
        expect(bar.automaticallyImplyLeading, isFalse);
        expect(bar.centerTitle, isTrue);
      });
    });

    group('search mode', () {
      testWidgets('shows the compact field only while search is active', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            CarinaAppBar.withSearch(
              onSearchChanged: (_) {},
              onSearchToggle: () {},
              isSearchActive: false,
            ),
          ),
        );

        expect(find.byType(CarinaSearchField), findsNothing);
        expect(find.byType(Spacer), findsOneWidget);

        await tester.pumpWidget(
          wrap(
            CarinaAppBar.withSearch(
              onSearchChanged: (_) {},
              onSearchToggle: () {},
              isSearchActive: true,
            ),
          ),
        );

        expect(find.byType(CarinaSearchField), findsOneWidget);
        expect(find.byType(Spacer), findsNothing);
      });

      testWidgets('flips the toggle glyph and reports the tap', (tester) async {
        var toggles = 0;

        await tester.pumpWidget(
          wrap(
            CarinaAppBar.withSearch(
              onSearchChanged: (_) {},
              onSearchToggle: () => toggles++,
              isSearchActive: false,
            ),
          ),
        );

        expect(find.byIcon(Icons.search), findsOneWidget);
        await tester.tap(find.byIcon(Icons.search));
        await tester.pump();
        expect(toggles, 1);

        await tester.pumpWidget(
          wrap(
            CarinaAppBar.withSearch(
              onSearchChanged: (_) {},
              onSearchToggle: () => toggles++,
              isSearchActive: true,
            ),
          ),
        );

        expect(find.byIcon(Icons.close), findsOneWidget);
      });

      testWidgets('takes both toggle tooltips from MaterialLocalizations', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            CarinaAppBar.withSearch(
              onSearchChanged: (_) {},
              onSearchToggle: () {},
              isSearchActive: false,
            ),
          ),
        );

        expect(
          tester.widget<Tooltip>(find.byType(Tooltip)).message,
          stringsOf(tester).searchFieldLabel,
        );

        await tester.pumpWidget(
          wrap(
            CarinaAppBar.withSearch(
              onSearchChanged: (_) {},
              onSearchToggle: () {},
              isSearchActive: true,
            ),
          ),
        );

        expect(
          tester.widget<Tooltip>(find.byType(Tooltip)).message,
          stringsOf(tester).closeButtonTooltip,
        );
      });

      testWidgets('closeSearchTooltip overrides the close wording', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            CarinaAppBar.withSearch(
              onSearchChanged: (_) {},
              onSearchToggle: () {},
              isSearchActive: true,
              closeSearchTooltip: 'Close search',
            ),
          ),
        );

        expect(
          tester.widget<Tooltip>(find.byType(Tooltip)).message,
          'Close search',
        );
      });

      testWidgets('searchTooltip overrides the open-search wording', (
        tester,
      ) async {
        await tester.pumpWidget(
          wrap(
            CarinaAppBar.withSearch(
              onSearchChanged: (_) {},
              onSearchToggle: () {},
              isSearchActive: false,
              searchTooltip: 'Find a book',
            ),
          ),
        );

        // The platform's word and the app's read alike in English and
        // differently in sixteen other languages, which is why this slot
        // exists at all.
        expect(
          tester.widget<Tooltip>(find.byType(Tooltip)).message,
          'Find a book',
        );
      });

      testWidgets('searchButtonKey bounds the toggle, not the bar', (
        tester,
      ) async {
        final anchor = GlobalKey();
        await tester.pumpWidget(
          wrap(
            CarinaAppBar.withSearch(
              onSearchChanged: (_) {},
              onSearchToggle: () {},
              isSearchActive: false,
              searchButtonKey: anchor,
            ),
          ),
        );

        expect(find.byKey(anchor), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(anchor),
            matching: find.byIcon(Icons.search),
          ),
          findsOneWidget,
        );
        expect(
          tester.getSize(find.byKey(anchor)),
          const Size(
            CarinaSpacing.minTouchTarget,
            CarinaSpacing.minTouchTarget,
          ),
        );
      });

      testWidgets('searchHint reaches the field', (tester) async {
        await tester.pumpWidget(
          wrap(
            CarinaAppBar.withSearch(
              onSearchChanged: (_) {},
              onSearchToggle: () {},
              isSearchActive: true,
              searchHint: 'Find anything',
            ),
          ),
        );

        expect(find.text('Find anything'), findsOneWidget);
      });
    });

    group('action mode', () {
      testWidgets('spreads its three slots across the bar', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaAppBar.action(
              leadingAction: Text('Cancel'),
              centerWidget: Text('2 selected'),
              trailingAction: Text('Delete'),
            ),
          ),
        );

        final row = tester.widget<Row>(
          find
              .ancestor(of: find.text('Cancel'), matching: find.byType(Row))
              .first,
        );
        expect(row.mainAxisAlignment, MainAxisAlignment.spaceBetween);
        expect(
          tester.getCenter(find.text('Cancel')).dx,
          lessThan(tester.getCenter(find.text('2 selected')).dx),
        );
        expect(
          tester.getCenter(find.text('2 selected')).dx,
          lessThan(tester.getCenter(find.text('Delete')).dx),
        );
      });

      testWidgets('omits the centre slot when it is not given', (tester) async {
        await tester.pumpWidget(
          wrap(
            const CarinaAppBar.action(
              leadingAction: Text('Cancel'),
              trailingAction: Text('Delete'),
            ),
          ),
        );

        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('Delete'), findsOneWidget);
      });
    });
  });
}
