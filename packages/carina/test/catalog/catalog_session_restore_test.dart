// Ported from fablum's
// test/features/opds/widgets/catalog/catalog_session_restore_test.dart. The
// donor pumped a surface to get at the controller; carina's levels are
// headless, so the same assertions run with no widget at all.
import 'package:carina/catalog.dart';
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';

  ({CatalogLevels levels, CatalogBrowseControllers controllers}) reopen(
    FakeCatalogSource source,
    CatalogSession session,
  ) {
    final controllers = CatalogBrowseControllers(
      ownedItemLookup: FakeOwnedItemLookup().call,
    );
    return (
      levels: CatalogLevels(
        source: source,
        controllers: controllers,
        stack: CatalogCrumbStack(
          session: session,
          rootUrl: front,
          rootTitle: 'A saved source',
        ),
      ),
      controllers: controllers,
    );
  }

  CatalogSession sessionLeftAt({
    String? language,
    ItemKind? kind,
    CatalogEntry? openItem,
    List<CatalogCrumb> crumbs = const [
      CatalogCrumb(url: front, title: 'A source'),
      CatalogCrumb(url: '/shelf', title: 'A shelf'),
    ],
    double offset = 0,
  }) => CatalogSession()
    ..remember(
      front,
      CatalogPlace(
        crumbs: crumbs,
        offset: offset,
        language: language,
        kind: kind,
        openItem: openItem,
      ),
    );

  test('a source this process never opened restores nothing', () {
    final opened = reopen(FakeCatalogSource(), CatalogSession());
    expect(opened.levels.restoredPlace, isFalse);
    expect(opened.levels.restore(), isNull);
    expect(opened.levels.depth, 1);
  });

  test('the trail and the two answers are back before the first address', () {
    final session = sessionLeftAt(language: 'fr', kind: epubKind);
    final opened = reopen(FakeCatalogSource(), session);

    expect(opened.levels.restoredPlace, isTrue);
    expect(opened.levels.depth, 2);
    expect(opened.levels.crumbs.last.url, '/shelf');
    expect(opened.controllers.language.languageCode, 'fr');
    expect(opened.controllers.kind.selected, epubKind);
  });

  test(
    'restore re-asks the deepest level, with the answers composed in',
    () async {
      const record = CatalogCapabilities(languageQueryToken: 'l.');
      final source = FakeCatalogSource()
        ..feeds['/shelf?query=l.fr'] = catalogFeed(title: 'A shelf');
      final controllers = CatalogBrowseControllers(
        ownedItemLookup: FakeOwnedItemLookup().call,
      );
      CatalogLevels(
        source: source,
        controllers: controllers,
        stack: CatalogCrumbStack(
          session: sessionLeftAt(language: 'fr'),
          rootUrl: front,
          rootTitle: 'A saved source',
        ),
        capabilities: () => record,
      ).restore();

      await Future<void>.delayed(Duration.zero);
      expect(source.requested, ['/shelf?query=l.fr']);
    },
  );

  test('restore runs once: a refresh is not a second restore', () async {
    final source = FakeCatalogSource()..feeds['/shelf'] = catalogFeed();
    final levels = reopen(source, sessionLeftAt()).levels..restore();

    await Future<void>.delayed(Duration.zero);
    expect(levels.restore(), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(source.requested, ['/shelf']);
  });

  test('a place left at the front page asks for nothing', () async {
    final source = FakeCatalogSource();
    final levels = reopen(
      source,
      sessionLeftAt(
        crumbs: const [CatalogCrumb(url: front, title: 'A source')],
      ),
    ).levels..restore();

    await Future<void>.delayed(Duration.zero);
    expect(source.requested, isEmpty);
    expect(levels.onFrontPage, isTrue);
  });

  test(
    'the item whose page was open comes back for the surface to re-open',
    () {
      final entry = catalogEntry(
        id: 'open',
        title: 'An item',
        links: [catalogNavigationLink(href: '/items/1')],
      );
      final levels = reopen(
        FakeCatalogSource(),
        sessionLeftAt(openItem: entry),
      ).levels;

      expect(levels.crumbs.last.url, '/items/1');
      expect(levels.restore(), entry);
    },
  );

  test('the place survives a second reopen unchanged', () async {
    final session = sessionLeftAt(language: 'fr');
    final source = FakeCatalogSource()
      ..feeds['/shelf?query=l.fr'] = catalogFeed();

    reopen(source, session).levels.dispose();
    final second = reopen(source, session);
    expect(second.levels.depth, 2);
    expect(second.controllers.language.languageCode, 'fr');
  });
}
