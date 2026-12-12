// Ported from the OpdsFeed, saysNothingFound and "ways out" groups of
// fablum's test/features/opds/models/opds_feed_test.dart. The cases port
// whole; only the vocabulary and the builders change, and the recorded
// response the donor read is replaced by the two links each case is about.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

void main() {
  group('paging and search links', () {
    test('hasNext follows the next link', () {
      final withNext = catalogFeed(
        links: [catalogLink(href: '/p2', rel: CatalogLinkRel.next)],
      );
      expect(withNext.hasNext, isTrue);
      expect(withNext.nextLink?.href, '/p2');
      expect(catalogFeed().hasNext, isFalse);
      expect(catalogFeed().nextLink, isNull);
    });

    test('hasSearch follows the search link', () {
      final withSearch = catalogFeed(
        links: [catalogLink(href: '/s', rel: CatalogLinkRel.search)],
      );
      expect(withSearch.hasSearch, isTrue);
      expect(catalogFeed().hasSearch, isFalse);
    });

    test('returns the first search link when several exist', () {
      final feed = catalogFeed(
        links: [
          catalogLink(href: '/s1', rel: CatalogLinkRel.search),
          catalogLink(href: '/s2', rel: CatalogLinkRel.search),
        ],
      );
      expect(feed.searchLink?.href, '/s1');
    });

    test('keeps the optional fields the source wrote', () {
      final feed = catalogFeed(
        author: 'The source',
        subtitle: 'A second line',
        icon: '/icon.png',
      );
      expect(feed.author, 'The source');
      expect(feed.subtitle, 'A second line');
      expect(feed.icon, '/icon.png');
    });
  });

  group('landingPage', () {
    test("is the source's own web page for this response", () {
      final feed = catalogFeed(
        links: [
          catalogLink(
            href: 'https://example.test/items/1',
            rel: CatalogLinkRel.alternate,
            type: 'text/html',
          ),
        ],
      );
      expect(feed.landingPage, 'https://example.test/items/1');
    });

    test('is null when the source published none', () {
      expect(catalogFeed().landingPage, isNull);
    });

    test('ignores an alternate that is not a web page', () {
      final feed = catalogFeed(
        links: [
          catalogLink(
            href: 'https://example.test/items/1.xml',
            rel: CatalogLinkRel.alternate,
            type: 'application/x-catalog',
          ),
        ],
      );
      expect(feed.landingPage, isNull);
    });

    test('ignores an address no browser can open', () {
      final feed = catalogFeed(
        links: [
          catalogLink(
            href: 'data:text/html,<p>inlined</p>',
            rel: CatalogLinkRel.alternate,
            type: 'text/html',
          ),
        ],
      );
      expect(feed.landingPage, isNull);
    });
  });

  group('saysNothingFound', () {
    CatalogFeed answer(List<CatalogEntry> entries) => catalogFeed(
      entries: entries,
      links: [catalogLink(href: '/front', rel: CatalogLinkRel.start)],
    );

    CatalogEntry backToFrontPage() => catalogEntry(
      id: 'none',
      title: 'No records found.',
      links: [catalogNavigationLink(href: '/front')],
    );

    /// An app that can open one format, which is every app with a reader in
    /// it. Carina's own default accepts any acquisition relation at all.
    bool opensEpub(CatalogEntry entry) => entry.acquisitionLinks.any(
      (link) => link.type?.contains('epub') ?? false,
    );

    test("one row leading back to the source's own front page", () {
      expect(
        answer([backToFrontPage()]).saysNothingFound(holdsItem: opensEpub),
        isTrue,
      );
    });

    test('a response with no start link cannot be saying it', () {
      final feed = catalogFeed(entries: [backToFrontPage()]);
      expect(feed.saysNothingFound(holdsItem: opensEpub), isFalse);
    });

    test('a row that leads somewhere else is a result', () {
      final row = catalogEntry(
        id: 'r',
        links: [catalogNavigationLink(href: '/shelf')],
      );
      expect(answer([row]).saysNothingFound(holdsItem: opensEpub), isFalse);
    });

    test('a row that offers a file is an item, whatever it is titled', () {
      final row = catalogEntry(
        id: 'r',
        title: 'No records found.',
        links: [
          catalogNavigationLink(href: '/front'),
          catalogLink(href: '/f.epub', type: 'application/epub+zip'),
        ],
      );
      expect(answer([row]).saysNothingFound(holdsItem: opensEpub), isFalse);
    });

    test('a row offering only a file this app cannot open is not', () {
      // Main decided this with a format test, not a relation test
      // (`opds_feed.dart:52-61` at fablum's 3eb75a2e): a one-row answer whose
      // only file is a format the app cannot open is the source saying
      // nothing matched, and reading it as an ordinary list of one leaves the
      // reader with a row they cannot do anything with and no sentence.
      final row = catalogEntry(
        id: 'r',
        title: 'No records found.',
        links: [
          catalogNavigationLink(href: '/front'),
          catalogLink(href: '/f.mobi', type: 'application/x-mobipocket-ebook'),
        ],
      );
      expect(answer([row]).saysNothingFound(holdsItem: opensEpub), isTrue);
    });

    test('two rows are two results', () {
      final feed = answer([backToFrontPage(), backToFrontPage()]);
      expect(feed.saysNothingFound(holdsItem: opensEpub), isFalse);
    });

    test('an empty response said nothing: the body answers that itself', () {
      expect(answer(const []).saysNothingFound(holdsItem: opensEpub), isFalse);
    });
  });

  group('ways out', () {
    CatalogEntry edition(String id) => catalogEntry(
      id: id,
      links: [
        catalogLink(
          href: '/by/austen',
          rel: CatalogLinkRel.related,
          title: 'By Austen, Jane',
        ),
        catalogLink(
          href: '/on/love',
          rel: CatalogLinkRel.related,
          title: 'On Love stories',
        ),
      ],
    );

    test('de-duplicates the two rows by address', () {
      final feed = catalogFeed(entries: [edition('a'), edition('b')]);
      expect(feed.waysOut.map((link) => link.href), ['/by/austen', '/on/love']);
    });

    test('is empty where the source published none', () {
      expect(catalogFeed(entries: [catalogEntry(id: 'a')]).waysOut, isEmpty);
    });
  });
}
