// Ported from fablum's
// test/features/opds/widgets/catalog/catalog_session_rotation_test.dart.
//
// The donor pumped a window across the pane threshold and read the scroll
// controller the new band built. Carina's levels own no controller: the host
// reports where its list stands and asks where to put the next one, so the
// rule — the reader's place survives the band change — is asserted on that
// handover instead.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';

  CatalogLevels levelsOn(FakeCatalogSource source, {CatalogSession? session}) =>
      CatalogLevels(
        source: source,
        controllers: CatalogBrowseControllers(
          ownedItemLookup: FakeOwnedItemLookup().call,
        ),
        stack: CatalogCrumbStack(
          session: session ?? CatalogSession(),
          rootUrl: front,
          rootTitle: 'A saved source',
        ),
      );

  CatalogEntry folder(String id) => catalogEntry(
    id: id,
    title: id,
    links: [catalogNavigationLink(href: '/$id')],
  );

  test('a list that never moved asks for no restore', () async {
    final source = FakeCatalogSource()..feeds['/shelf'] = catalogFeed();
    final levels = levelsOn(source);
    await levels.openEntry(folder('shelf'));

    expect(levels.restoreScrollOffset(), isNull);
  });

  test(
    'the band change hands the reader\'s own offset to the new list',
    () async {
      final source = FakeCatalogSource()..feeds['/shelf'] = catalogFeed();
      final levels = levelsOn(source);
      await levels.openEntry(folder('shelf'));
      levels
        ..trackScroll(240)
        ..keepPlaceAcrossBand();

      expect(levels.restoreScrollOffset(), 240);
      expect(
        levels.restoreScrollOffset(),
        isNull,
        reason: 'the offset is handed over once, not on every rebuild',
      );
    },
  );

  test('a level still loading has no extent to put anything back into', () {
    final source = FakeCatalogSource()
      ..feeds['/shelf'] = catalogFeed()
      ..pending['/shelf'] = Completer();
    final levels = levelsOn(source);
    unawaited(levels.openEntry(folder('shelf')));
    levels
      ..trackScroll(240)
      ..keepPlaceAcrossBand();

    expect(levels.restoreScrollOffset(), isNull);
  });

  test('a restored place is put back once its level has answered', () async {
    final session = CatalogSession()
      ..remember(
        front,
        const CatalogPlace(
          crumbs: [
            CatalogCrumb(url: front, title: 'A source'),
            CatalogCrumb(url: '/shelf', title: 'A shelf'),
          ],
          offset: 360,
        ),
      );
    final source = FakeCatalogSource()..feeds['/shelf'] = catalogFeed();
    final levels = levelsOn(source, session: session);

    expect(
      levels.restoreScrollOffset(),
      isNull,
      reason: 'the level it belongs to has not been drawn yet',
    );

    levels.restore();
    await Future<void>.delayed(Duration.zero);
    expect(levels.restoreScrollOffset(), 360);
  });
}
