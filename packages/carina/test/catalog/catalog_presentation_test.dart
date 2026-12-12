// Ported from fablum's opds_catalog_page_presentation and
// opds_catalog_sheet_presentation cases: what each host's header draws for one
// frame of chrome.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogChrome chromeOf({
    bool hasOwnSearchField = false,
    bool searchActive = false,
    bool hasService = true,
    CatalogFeed? feed,
    void Function(GlobalKey)? onSwitchSource,
    GlobalKey? anchorKey,
    ValueChanged<String>? onSearchSubmitted,
    VoidCallback? onActivateSearch,
    VoidCallback? onClearSearch,
  }) {
    final search = CatalogSearchController();
    if (hasService) {
      search.service = const CatalogSearchService(
        template: 'https://source.test/search?q={searchTerms}',
        examples: [],
      );
    }
    if (searchActive) search.activateSearch();
    return CatalogChrome(
      feed: feed ?? catalogFeed(title: 'A source'),
      title: 'A source',
      stackDepth: 1,
      search: search,
      hasOwnSearchField: hasOwnSearchField,
      onNavigateBack: () {},
      onSearchSubmitted: onSearchSubmitted ?? (_) {},
      onActivateSearch: onActivateSearch ?? () {},
      onClearSearch: onClearSearch ?? () {},
      onSwitchSource: onSwitchSource,
      anchorKey: anchorKey,
    );
  }

  group('what the chrome itself answers', () {
    test('a screen with its own field takes the header out of the search', () {
      final chrome = chromeOf(hasOwnSearchField: true, searchActive: true);

      expect(chrome.canSearchFromHeader, isFalse);
      expect(chrome.isHeaderSearchActive, isFalse);
      expect(chrome.isSearchActive, isTrue);
    });

    test('a source with no search service offers no header control', () {
      expect(chromeOf(hasService: false).canSearchFromHeader, isFalse);
    });
  });

  group('the page header', () {
    testWidgets('draws the source\'s name and its search control', (
      tester,
    ) async {
      await pumpChrome(
        tester,
        Builder(
          builder: (context) => Scaffold(
            appBar: CatalogPagePresentation.appBarFor(context, chromeOf()),
          ),
        ),
      );

      expect(find.text('A source'), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);
    });

    testWidgets('an open search replaces the title with the field', (
      tester,
    ) async {
      await pumpChrome(
        tester,
        Builder(
          builder: (context) => Scaffold(
            appBar: CatalogPagePresentation.appBarFor(
              context,
              chromeOf(searchActive: true),
            ),
          ),
        ),
      );

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('the submitted query is what the session is told', (
      tester,
    ) async {
      final submitted = <String>[];
      await pumpChrome(
        tester,
        Builder(
          builder: (context) => Scaffold(
            appBar: CatalogPagePresentation.appBarFor(
              context,
              chromeOf(searchActive: true, onSearchSubmitted: submitted.add),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'whales');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(submitted, ['whales']);
    });

    testWidgets('a host that cannot switch draws no chevron', (tester) async {
      await pumpChrome(
        tester,
        Builder(
          builder: (context) => Scaffold(
            appBar: CatalogPagePresentation.appBarFor(context, chromeOf()),
          ),
        ),
      );

      expect(find.byIcon(Icons.expand_more), findsNothing);
    });

    testWidgets('a host that can switch binds the key to the callback', (
      tester,
    ) async {
      final key = GlobalKey();
      final opened = <GlobalKey>[];
      await pumpChrome(
        tester,
        Builder(
          builder: (context) => Scaffold(
            appBar: CatalogPagePresentation.appBarFor(
              context,
              chromeOf(anchorKey: key, onSwitchSource: opened.add),
            ),
          ),
        ),
      );

      await tester.tap(find.text('A source'));
      expect(opened, [key]);
    });
  });

  group('the sheet header', () {
    testWidgets('draws the name, and the field under it during a search', (
      tester,
    ) async {
      await pumpChrome(
        tester,
        Builder(
          builder: (context) => CatalogSheetPresentation.title(
            context,
            chromeOf(searchActive: true),
          ),
        ),
      );

      expect(find.text('A source'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('its trailing control opens and closes the search', (
      tester,
    ) async {
      final chrome = chromeOf();
      await pumpChrome(
        tester,
        CatalogSheetPresentation.trailing(chrome) ?? const SizedBox(),
      );
      expect(find.byIcon(Icons.search), findsOneWidget);

      await pumpChrome(
        tester,
        CatalogSheetPresentation.trailing(chromeOf(searchActive: true)) ??
            const SizedBox(),
      );
      expect(find.byIcon(Icons.close), findsOneWidget);
    });

    testWidgets('a source with no search service gets no control at all', (
      tester,
    ) async {
      expect(
        CatalogSheetPresentation.trailing(chromeOf(hasService: false)),
        isNull,
      );
    });
  });
}
