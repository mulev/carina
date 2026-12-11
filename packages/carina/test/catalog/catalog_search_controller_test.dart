// Ported from fablum's
// test/features/opds/controllers/opds_search_controller_test.dart.
//
// The donor's `textController` ownership ports with it: this controller owns
// the text its session's search field draws from, because that field moves
// between the front page and the rail and this object is the one place the
// query survives the move. The rendered text after a clear is pinned where it
// is visible, in `catalog_view_search_test.dart`.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = CatalogSearchService(
    template: 'https://source.test/search?query={searchTerms}',
    examples: ['austen', 'verne'],
  );

  CatalogSearchController controllerWithService() =>
      CatalogSearchController()..service = service;

  group('initial state', () {
    test('search is not active, nothing is being shown, no service', () {
      final controller = CatalogSearchController();
      expect(controller.isSearchActive, isFalse);
      expect(controller.currentSearchQuery, isNull);
      expect(controller.hasActiveSearch, isFalse);
      expect(controller.service, isNull);
      expect(controller.hasSearchService, isFalse);
      expect(controller.showsSearchExamples, isFalse);
    });
  });

  group('activateSearch', () {
    test('opens the field and notifies', () {
      final controller = CatalogSearchController();
      var notified = 0;
      controller
        ..addListener(() => notified++)
        ..activateSearch();
      expect(controller.isSearchActive, isTrue);
      expect(notified, 1);
    });

    test('an open field with examples and no query shows the examples', () {
      final controller = controllerWithService()..activateSearch();
      expect(controller.showsSearchExamples, isTrue);
      controller.performSearch('austen');
      expect(controller.showsSearchExamples, isFalse);
    });

    test('a source that published no examples shows none', () {
      final controller = CatalogSearchController()
        ..service = const CatalogSearchService(
          template: 'https://source.test/s?query={searchTerms}',
          examples: [],
        )
        ..activateSearch();
      expect(controller.showsSearchExamples, isFalse);
    });
  });

  group('performSearch', () {
    test('sends the query where the source said to send it', () {
      final controller = controllerWithService();
      expect(
        controller.performSearch('austen'),
        'https://source.test/search?query=austen',
      );
      expect(controller.currentSearchQuery, 'austen');
      expect(controller.hasActiveSearch, isTrue);
    });

    test('percent-encodes what the reader typed', () {
      final controller = controllerWithService();
      expect(
        controller.performSearch('pride & prejudice'),
        'https://source.test/search?query=pride%20%26%20prejudice',
      );
    });

    test('the placeholder is matched whatever its case', () {
      final controller = CatalogSearchController()
        ..service = const CatalogSearchService(
          template: 'https://source.test/s?query={SEARCHTERMS}',
          examples: [],
        );
      expect(
        controller.performSearch('austen'),
        'https://source.test/s?query=austen',
      );
    });

    test('trims what the reader typed', () {
      final controller = controllerWithService();
      expect(
        controller.performSearch('  austen  '),
        'https://source.test/search?query=austen',
      );
      expect(controller.currentSearchQuery, 'austen');
    });

    test('a blank query is no search', () {
      final controller = controllerWithService();
      expect(controller.performSearch('   '), isNull);
      expect(controller.hasActiveSearch, isFalse);
    });

    test('no service, no search: nothing is guessed', () {
      final controller = CatalogSearchController();
      expect(controller.performSearch('austen'), isNull);
      expect(controller.hasActiveSearch, isFalse);
    });

    test('notifies after a search', () {
      final controller = controllerWithService();
      var notified = 0;
      controller
        ..addListener(() => notified++)
        ..performSearch('austen');
      expect(notified, 1);
    });
  });

  group('clearSearch', () {
    test('closes the field and drops the query', () {
      final controller = controllerWithService()
        ..activateSearch()
        ..performSearch('austen')
        ..clearSearch();
      expect(controller.isSearchActive, isFalse);
      expect(controller.currentSearchQuery, isNull);
      expect(controller.hasActiveSearch, isFalse);
    });

    test('keeps the service: the source can still be searched', () {
      final controller = controllerWithService()..clearSearch();
      expect(controller.hasSearchService, isTrue);
    });

    test('notifies', () {
      final controller = controllerWithService();
      var notified = 0;
      controller
        ..addListener(() => notified++)
        ..clearSearch();
      expect(notified, 1);
    });
  });

  group('CatalogSearchService.of', () {
    test('is the record it was documented in', () {
      const record = CatalogCapabilities(
        searchTemplate: 'https://source.test/s?query={searchTerms}',
        searchExamples: ['austen'],
      );
      final resolved = CatalogSearchService.of(record);
      expect(resolved?.template, record.searchTemplate);
      expect(resolved?.examples, ['austen']);
    });

    test('is null where the source documents no search at all', () {
      expect(CatalogSearchService.of(CatalogCapabilities.stranger), isNull);
    });
  });
}
