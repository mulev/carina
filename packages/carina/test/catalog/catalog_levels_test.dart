// Ported from fablum's
// test/features/opds/widgets/catalog/opds_catalog_levels_test.dart. The donor
// mocked its OPDS service; carina drives the hand-written fake source, which
// is the same oracle with the dialect taken out.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';

  CatalogEntry item(String id) => catalogEntry(
    id: id,
    title: id,
    links: [catalogLink(href: '/$id')],
  );

  CatalogEntry folder(String id, {String? summary}) => catalogEntry(
    id: id,
    title: id,
    summary: summary,
    links: [catalogNavigationLink(href: '/$id')],
  );

  ({CatalogLevels levels, CatalogBrowseControllers controllers}) open(
    FakeCatalogSource source, {
    CatalogSession? session,
    CatalogCapabilities capabilities = CatalogCapabilities.stranger,
    List<CatalogEntry> frontPageItems = const [],
  }) {
    final controllers = CatalogBrowseControllers(
      ownedItemLookup: FakeOwnedItemLookup().call,
    );
    final levels = CatalogLevels(
      source: source,
      controllers: controllers,
      stack: CatalogCrumbStack(
        session: session ?? CatalogSession(),
        rootUrl: front,
        rootTitle: 'A saved source',
      ),
      capabilities: () => capabilities,
      frontPageItems: () => frontPageItems,
    );
    return (levels: levels, controllers: controllers);
  }

  test('a fresh session is on the front page and has asked for nothing', () {
    final source = FakeCatalogSource();
    final levels = open(source).levels;
    expect(levels.onFrontPage, isTrue);
    expect(levels.depth, 1);
    expect(levels.feed, isNull);
    expect(levels.currentUrl, front);
    expect(source.requested, isEmpty);
    expect(levels.statusLineSpec, isNull);
  });

  test('opening a level fetches it, raw', () async {
    final source = FakeCatalogSource()
      ..feeds['/shelf'] = catalogFeed(title: 'A shelf', entries: [item('a')]);
    final levels = open(source).levels;
    await levels.openEntry(folder('shelf', summary: '18 items'));

    expect(source.requested, ['/shelf']);
    expect(levels.feed?.title, 'A shelf');
    expect(levels.depth, 2);
    expect(levels.title, 'shelf');
    expect(levels.onFrontPage, isFalse);
    expect(levels.statusLineSpec?.kind, CatalogListKind.wayIn);
    expect(levels.statusLineSpec?.sourceCount, '18 items');
  });

  test('a row the source published no address for opens nothing', () async {
    final source = FakeCatalogSource();
    final levels = open(source).levels;
    await levels.openEntry(item('a'));
    expect(source.requested, isEmpty);
    expect(levels.depth, 1);
  });

  test('walking back to the front page asks for nothing', () async {
    final source = FakeCatalogSource()..feeds['/shelf'] = catalogFeed();
    final levels = open(source, frontPageItems: [item('a')]).levels;
    await levels.openEntry(folder('shelf'));
    levels.returnToFrontPage();

    expect(source.requested, ['/shelf']);
    expect(levels.onFrontPage, isTrue);
    expect(levels.feed, isNull);
    expect(levels.depth, 1);
  });

  test('back at the front page does nothing at all', () async {
    final source = FakeCatalogSource();
    final levels = open(source).levels;
    await levels.back();
    expect(source.requested, isEmpty);
    expect(levels.depth, 1);
  });

  test('a reload repeats the address on screen, not the root', () async {
    final source = FakeCatalogSource()..feeds['/shelf'] = catalogFeed();
    final levels = open(source).levels;
    await levels.openEntry(folder('shelf'));
    await levels.reloadLast();

    expect(source.requested, ['/shelf', '/shelf']);
  });

  test('a failure is typed, and the level keeps its place', () async {
    final source = FakeCatalogSource()
      ..failures['/shelf'] = const CatalogBusyError('/shelf');
    final levels = open(source).levels;
    await levels.openEntry(folder('shelf'));

    expect(levels.error, isA<CatalogBusyError>());
    expect(levels.isLoading, isFalse);
    expect(levels.depth, 2);
  });

  test('anything the source did not name is a network failure', () async {
    final source = FakeCatalogSource()
      ..failures['/shelf'] = StateError('a plugin blew up');
    final levels = open(source).levels;
    await levels.openEntry(folder('shelf'));

    expect(levels.error, isA<CatalogNetworkError>());
  });

  test('an empty level is the reader\'s answer, and is asked once', () async {
    final source = FakeCatalogSource()..feeds['/shelf'] = catalogFeed();
    final levels = open(source).levels;
    await levels.openEntry(folder('shelf'));

    expect(levels.feed?.entries, isEmpty);
    expect(source.requested, ['/shelf']);
  });

  test('every level the reader walks into carries the answers', () async {
    const record = CatalogCapabilities(
      languageQueryToken: 'l.',
      languageCodes: ['en', 'fr'],
    );
    final source = FakeCatalogSource()
      ..feeds['https://source.test/shelf?query=l.fr'] = catalogFeed();
    final opened = open(source, capabilities: record);
    opened.controllers.language.setLanguage('fr');
    await opened.levels.open('https://source.test/shelf', 'A shelf');

    expect(source.requested, ['https://source.test/shelf?query=l.fr']);
    expect(opened.levels.crumbs.last.url, 'https://source.test/shelf');
  });

  test('a surface that names no record narrows nothing', () async {
    final source = FakeCatalogSource()
      ..feeds['https://source.test/shelf'] = catalogFeed();
    final opened = open(source);
    opened.controllers.language.setLanguage('fr');
    await opened.levels.open('https://source.test/shelf', 'A shelf');

    expect(source.requested, ['https://source.test/shelf']);
  });

  group('the trail', () {
    Future<CatalogLevels> threeDeep(FakeCatalogSource source) async {
      source
        ..feeds['/shelf'] = catalogFeed(title: 'A shelf')
        ..feeds['/author'] = catalogFeed(title: 'An author');
      final levels = open(source).levels;
      await levels.openEntry(folder('shelf'));
      await levels.openEntry(folder('author'));
      return levels;
    }

    test('walking to a crumb drops every crumb below it', () async {
      final source = FakeCatalogSource();
      final levels = await threeDeep(source);
      expect(levels.depth, 3);

      await levels.goToCrumb(1);
      expect(levels.depth, 2);
      expect(levels.crumbs.last.url, '/shelf');
      expect(source.requested, ['/shelf', '/author', '/shelf']);
    });

    test('crumb zero is the front page, and it asks for nothing', () async {
      final source = FakeCatalogSource();
      final levels = await threeDeep(source);
      await levels.goToCrumb(0);

      expect(levels.onFrontPage, isTrue);
      expect(source.requested, ['/shelf', '/author']);
    });

    test('the crumb on screen is not a target', () async {
      final source = FakeCatalogSource();
      final levels = await threeDeep(source);
      await levels.goToCrumb(2);
      await levels.goToCrumb(-1);

      expect(levels.depth, 3);
      expect(source.requested, ['/shelf', '/author']);
    });

    test('back is one crumb', () async {
      final source = FakeCatalogSource();
      final levels = await threeDeep(source);
      await levels.back();

      expect(levels.depth, 2);
      expect(levels.crumbs.last.url, '/shelf');
    });

    test('deeper than a way in is a crumb, not a way in', () async {
      final source = FakeCatalogSource();
      final levels = await threeDeep(source);
      expect(levels.statusLineSpec?.kind, CatalogListKind.crumb);
      expect(levels.statusLineSpec?.sourceName, 'A saved source');
    });

    test('renaming the root moves crumb zero only', () async {
      final source = FakeCatalogSource();
      final levels = await threeDeep(source);
      levels.renameRoot('The real name');
      expect(levels.crumbs.first.title, 'The real name');
      expect(levels.crumbs.last.title, 'author');
    });

    test('an open item ends the trail and comes off again', () async {
      final source = FakeCatalogSource();
      final levels = await threeDeep(source);
      levels.showItem(item('open'));
      expect(levels.crumbs.last.title, 'open');
      levels.showItem(null);
      expect(levels.crumbs.last.title, 'author');
    });
  });

  group('search', () {
    const template = 'https://source.test/s?query={searchTerms}';

    ({CatalogLevels levels, FakeCatalogSource source}) searchable() {
      final source = FakeCatalogSource()
        ..feeds['https://source.test/s?query=austen'] = catalogFeed(
          title: 'Items: austen',
        )
        ..feeds['https://source.test/s?query=verne'] = catalogFeed(
          title: 'Items: verne',
        );
      final opened = open(source);
      opened.controllers.resolveSearchService(
        const CatalogCapabilities(searchTemplate: template),
      );
      return (levels: opened.levels, source: source);
    }

    test('a search is a level of its own, named by the source', () async {
      final it = searchable();
      await it.levels.search('austen');

      expect(it.levels.depth, 2);
      expect(it.levels.crumbs.last.title, 'Items: austen');
      expect(it.levels.statusLineSpec?.kind, CatalogListKind.search);
      expect(it.levels.statusLineSpec?.subject, 'austen');
    });

    test(
      'searching again from inside a search is one crumb, not two',
      () async {
        final it = searchable();
        await it.levels.search('austen');
        await it.levels.search('verne');

        expect(it.levels.depth, 2);
        expect(it.levels.crumbs.last.title, 'Items: verne');
      },
    );

    test('a search whose response never arrives keeps the query', () async {
      const failing = 'https://source.test/s?query=doyle';
      final it = searchable();
      it.source
        ..feeds['/shelf'] = catalogFeed(title: 'A shelf')
        ..failures[failing] = const CatalogGoneError(failing);
      await it.levels.openEntry(folder('shelf'));
      await it.levels.search('doyle');

      expect(it.levels.crumbs.last.title, 'doyle');
      expect(it.levels.error, isA<CatalogGoneError>());
      expect(it.levels.depth, 3);
    });

    test(
      'clearing a performed search walks back and costs no request',
      () async {
        final it = searchable();
        await it.levels.search('austen');
        it.levels.clearSearch();

        expect(it.levels.depth, 1);
        expect(it.source.requested, ['https://source.test/s?query=austen']);
      },
    );

    test('a field opened and never used has no crumb to pop', () {
      final it = searchable();
      it.levels.clearSearch();
      expect(it.levels.depth, 1);
    });

    test('a source with no search service asks for nothing', () async {
      final source = FakeCatalogSource();
      final levels = open(source).levels;
      await levels.search('austen');
      expect(source.requested, isEmpty);
      expect(levels.depth, 1);
    });
  });

  group('pages that append', () {
    FakeCatalogSource paged() => FakeCatalogSource()
      ..feeds['/shelf'] = catalogFeed(
        title: 'A shelf',
        entries: [item('a')],
        links: [catalogLink(href: '/shelf?p=2', rel: CatalogLinkRel.next)],
      )
      ..feeds['/shelf?p=2'] = catalogFeed(
        title: 'Page two',
        entries: [item('b')],
      );

    test('the next page is appended, and the level keeps its name', () async {
      final source = paged();
      final levels = open(source).levels;
      await levels.openEntry(folder('shelf'));
      await levels.loadNextPage();

      expect(levels.feed?.entries.map((e) => e.id), ['a', 'b']);
      expect(levels.feed?.title, 'A shelf');
      expect(levels.isLoading, isFalse);
      expect(levels.currentUrl, '/shelf');
    });

    test('a level with no next page asks for nothing', () async {
      final source = FakeCatalogSource()..feeds['/shelf'] = catalogFeed();
      final levels = open(source).levels;
      await levels.openEntry(folder('shelf'));
      await levels.loadNextPage();

      expect(source.requested, ['/shelf']);
    });

    test('a failed page keeps the list and is not asked again', () async {
      final source = paged()
        ..failures['/shelf?p=2'] = const CatalogBusyError('/shelf?p=2');
      final levels = open(source).levels;
      await levels.openEntry(folder('shelf'));
      await levels.loadNextPage();
      await levels.loadNextPage();

      expect(levels.feed?.entries.map((e) => e.id), ['a']);
      expect(levels.error, isNull);
      expect(levels.isLoadingNextPage, isFalse);
      expect(source.requested, ['/shelf', '/shelf?p=2']);
    });

    test('a new level starts with its paging chain intact', () async {
      final source = paged()..feeds['/other'] = catalogFeed(title: 'Other');
      final levels = open(source).levels;
      await levels.openEntry(folder('shelf'));
      await levels.loadNextPage();
      await levels.openEntry(folder('other'));
      await levels.loadNextPage();

      expect(source.requested, ['/shelf', '/shelf?p=2', '/other']);
      expect(levels.isLoadingNextPage, isFalse);
    });
  });

  group('a superseded load', () {
    test('does not land its response on the level that replaced it', () async {
      final source = FakeCatalogSource()
        ..pending['/slow'] = Completer<CatalogFeed>()
        ..feeds['/fast'] = catalogFeed(title: 'Fast');
      final levels = open(source).levels;

      final slow = levels.open('/slow', 'Slow');
      await levels.open('/fast', 'Fast');
      source.pending['/slow']!.complete(catalogFeed(title: 'Slow'));
      await slow;

      expect(levels.feed?.title, 'Fast');
    });

    test('does not report its failure over a level that loaded', () async {
      final source = FakeCatalogSource()
        ..pending['/slow'] = Completer<CatalogFeed>()
        ..feeds['/fast'] = catalogFeed(title: 'Fast');
      final levels = open(source).levels;

      final slow = levels.open('/slow', 'Slow');
      await levels.open('/fast', 'Fast');
      source.pending['/slow']!.completeError(const CatalogBusyError('/slow'));
      await slow;

      expect(levels.error, isNull);
      expect(levels.feed?.title, 'Fast');
    });
  });

  test('a disposed level writes its last place and then stays quiet', () async {
    final session = CatalogSession();
    final source = FakeCatalogSource()..feeds['/shelf'] = catalogFeed();
    final levels = open(source, session: session).levels;
    await levels.openEntry(folder('shelf'));
    levels
      ..trackScroll(240)
      ..dispose();

    final place = session.placeFor(front)!;
    expect(place.offset, 240);
    expect(place.crumbs.map((c) => c.url), [front, '/shelf']);
  });

  test('the answers are written into the place as they are given', () async {
    final session = CatalogSession();
    final source = FakeCatalogSource()..feeds['/shelf'] = catalogFeed();
    final opened = open(source, session: session);
    opened.controllers.language.setLanguage('fr');
    opened.controllers.kind.setKind(epubKind);
    await opened.levels.openEntry(folder('shelf'));

    final place = session.placeFor(front)!;
    expect(place.language, 'fr');
    expect(place.kind, epubKind);
  });
}
