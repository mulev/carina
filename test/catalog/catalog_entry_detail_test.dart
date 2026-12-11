// Ported from the `fetchBookDetail` cases of fablum's
// test/features/opds/services/opds_download_manager_test.dart. The format
// filter the donor applied to the extra links becomes "every link that offers
// a file", which is the rel-only reading carina is allowed to take.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry row(String id, List<String> detailAddresses) => catalogEntry(
    id: id,
    title: id,
    links: [
      for (final href in detailAddresses) catalogNavigationLink(href: href),
    ],
  );

  test('a row that names no detail address answers nothing', () async {
    final source = FakeCatalogSource();
    final detail = await CatalogEntryDetail.fetch(
      catalogEntry(
        id: 'a',
        links: [catalogLink(href: '/f')],
      ),
      source: source,
    );
    expect(detail, isNull);
    expect(source.requested, isEmpty);
  });

  test(
    'one detail response becomes the page, under the row\'s own id',
    () async {
      final source = FakeCatalogSource()
        ..feeds['/items/1'] = catalogFeed(
          title: 'The item',
          entries: [
            catalogEntry(
              id: 'detail-identity',
              title: 'The item',
              links: [
                catalogLink(href: '/f1'),
                catalogLink(href: '/cover.jpg', rel: CatalogLinkRel.image),
              ],
            ),
          ],
        );

      final detail = await CatalogEntryDetail.fetch(
        row('row-identity', ['/items/1']),
        source: source,
      );

      expect(detail!.entry.id, 'row-identity');
      expect(detail.entry.title, 'The item');
      expect(detail.entry.acquisitionLinks.map((l) => l.href), ['/f1']);
      expect(detail.feed.title, 'The item');
      expect(source.requested, ['/items/1']);
    },
  );

  test('every edition\'s files arrive on one page', () async {
    final source = FakeCatalogSource()
      ..feeds['/items/1'] = catalogFeed(
        entries: [
          catalogEntry(
            id: 'text',
            title: 'The item',
            links: [
              catalogLink(href: '/text'),
              catalogLink(href: '/cover.jpg', rel: CatalogLinkRel.image),
            ],
          ),
        ],
      )
      ..feeds['/items/2'] = catalogFeed(
        entries: [
          catalogEntry(id: 'first', title: 'The item', links: const []),
          catalogEntry(
            id: 'other',
            title: 'The item, read aloud',
            links: [catalogLink(href: '/audio')],
          ),
        ],
      );

    final detail = await CatalogEntryDetail.fetch(
      catalogEntry(
        id: 'row',
        title: 'The item',
        links: [catalogNavigationLink(href: '/items/1')],
        mergedMembers: [
          row('member', ['/items/2']),
        ],
      ),
      source: source,
    );

    expect(source.requested, ['/items/1', '/items/2']);
    expect(detail!.entry.acquisitionLinks.map((l) => l.href), [
      '/text',
      '/audio',
    ]);
    expect(detail.feed.entries.first.id, 'text');
  });

  test('an item with no artwork of its own takes another edition\'s', () async {
    final source = FakeCatalogSource()
      ..feeds['/items/1'] = catalogFeed(
        entries: [
          catalogEntry(id: 'bare', title: 'The item', links: const []),
          catalogEntry(
            id: 'illustrated',
            title: 'The item',
            links: [
              catalogLink(href: '/cover.jpg', rel: CatalogLinkRel.thumbnail),
            ],
          ),
        ],
      );

    final detail = await CatalogEntryDetail.fetch(
      row('row', ['/items/1']),
      source: source,
    );
    expect(detail!.entry.coverUrl, '/cover.jpg');
  });

  test('an item that has its own artwork keeps it', () async {
    final source = FakeCatalogSource()
      ..feeds['/items/1'] = catalogFeed(
        entries: [
          catalogEntry(
            id: 'own',
            title: 'The item',
            links: [catalogLink(href: '/own.jpg', rel: CatalogLinkRel.image)],
          ),
          catalogEntry(
            id: 'other',
            title: 'The item',
            links: [catalogLink(href: '/other.jpg', rel: CatalogLinkRel.image)],
          ),
        ],
      );

    final detail = await CatalogEntryDetail.fetch(
      row('row', ['/items/1']),
      source: source,
    );
    expect(detail!.entry.coverUrl, '/own.jpg');
  });

  test('a detail response holding nothing answers nothing', () async {
    final source = FakeCatalogSource()..feeds['/items/1'] = catalogFeed();
    final detail = await CatalogEntryDetail.fetch(
      row('row', ['/items/1']),
      source: source,
    );
    expect(detail, isNull);
  });

  test('a failure is the caller\'s to handle, never swallowed here', () async {
    final source = FakeCatalogSource()
      ..failures['/items/1'] = const CatalogGoneError('/items/1');
    await expectLater(
      CatalogEntryDetail.fetch(row('row', ['/items/1']), source: source),
      throwsA(isA<CatalogGoneError>()),
    );
  });
}
