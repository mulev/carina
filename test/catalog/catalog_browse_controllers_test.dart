// Ported from fablum's
// test/features/opds/widgets/catalog/opds_catalog_controllers_test.dart.
//
// The donor's download manager is Phase 19's and is injected by the app, so
// the set is three controllers and the owned-item answers. Its search-service
// lookup was a second request; carina reads the record the front page already
// probed, so the donor's "a lookup that resolves after the switch is dropped"
// case has nothing left to race and does not port.
import 'package:carina/catalog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

void main() {
  CatalogBrowseControllers build({
    CatalogSearchController? search,
    CatalogLanguageFilterController? language,
    CatalogKindFilterController? kind,
  }) => CatalogBrowseControllers(
    ownedItemLookup: FakeOwnedItemLookup().call,
    search: search,
    language: language,
    kind: kind,
  );

  test('every collaborator a browsing session needs is there', () {
    final controllers = build();
    expect(controllers.search, isNotNull);
    expect(controllers.language, isNotNull);
    expect(controllers.kind, isNotNull);
    expect(controllers.ownedItems, isNotNull);
    expect(controllers.language.languageCode, isNull);
    expect(controllers.kind.selected, isNull);
  });

  test('creates the ones it was not given, and disposes exactly those', () {
    final handedIn = CatalogSearchController();
    final controllers = build(search: handedIn)..dispose();

    // A disposed notifier throws when a listener is added; one that was handed
    // in is still the host's to use.
    handedIn.addListener(() {});
    expect(
      () => controllers.language.addListener(() {}),
      throwsA(isA<FlutterError>()),
    );
    handedIn.dispose();
  });

  test('one listener hears every one of them', () {
    final controllers = build();
    var notified = 0;
    void listener() => notified++;

    controllers
      ..addListener(listener)
      ..search.activateSearch();
    expect(notified, 1);

    controllers.language.setLanguage('fr');
    expect(notified, 2);

    controllers
      ..removeListener(listener)
      ..kind.setKind(null);
    controllers.search.clearSearch();
    expect(notified, 2);

    controllers.dispose();
  });

  test('the search service is the record the front page already read', () {
    final controllers = build();
    expect(controllers.search.hasSearchService, isFalse);

    controllers.resolveSearchService(
      const CatalogCapabilities(
        searchTemplate: 'https://source.test/s?query={searchTerms}',
        searchExamples: ['austen'],
      ),
    );
    expect(controllers.search.service?.examples, ['austen']);

    controllers
      ..resolveSearchService(CatalogCapabilities.stranger)
      ..dispose();
  });
}
