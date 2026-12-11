// Ported whole from fablum's
// test/features/opds/models/opds_feed_append_page_test.dart.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

void main() {
  CatalogFeed page({
    required String name,
    required List<CatalogEntry> entries,
    List<CatalogLink> links = const [],
  }) => catalogFeed(title: name, entries: entries, links: links);

  CatalogLink paging(CatalogLinkRel rel, String href) =>
      catalogLink(href: href, rel: rel);

  final one = catalogEntry(id: '1');
  final two = catalogEntry(id: '2');
  final three = catalogEntry(id: '3');

  test('rows concatenate, page one first', () {
    final merged = page(
      name: 'Page one',
      entries: [one],
    ).appendPage(page(name: 'Page two', entries: [two]));
    expect(merged.entries.map((e) => e.id), ['1', '2']);
  });

  test("the chain advances: the merged next link is page two's", () {
    final merged =
        page(
          name: 'Page one',
          entries: [one],
          links: [paging(CatalogLinkRel.next, '/p2')],
        ).appendPage(
          page(
            name: 'Page two',
            entries: [two],
            links: [paging(CatalogLinkRel.next, '/p3')],
          ),
        );
    expect(merged.nextLink?.href, '/p3');
  });

  test('a last page ends the chain', () {
    final merged = page(
      name: 'Page one',
      entries: [one],
      links: [paging(CatalogLinkRel.next, '/p2')],
    ).appendPage(page(name: 'Page two', entries: [two]));
    expect(merged.hasNext, isFalse);
  });

  test('page one keeps every link that is not about paging', () {
    final merged = page(
      name: 'Page one',
      entries: [one],
      links: [
        paging(CatalogLinkRel.search, '/search'),
        paging(CatalogLinkRel.start, '/front'),
        paging(CatalogLinkRel.next, '/p2'),
      ],
    ).appendPage(page(name: 'Page two', entries: [two]));
    expect(merged.hasSearch, isTrue);
    expect(merged.title, 'Page one');
    expect(
      merged.links.where((l) => l.rel == CatalogLinkRel.start).single.href,
      '/front',
    );
  });

  test("page two's first and previous arrive on the merged response", () {
    final merged =
        page(
          name: 'Page one',
          entries: [one],
          links: [paging(CatalogLinkRel.next, '/p2')],
        ).appendPage(
          page(
            name: 'Page two',
            entries: [two],
            links: [
              paging(CatalogLinkRel.previous, '/p1'),
              paging(CatalogLinkRel.first, '/p1'),
              paging(CatalogLinkRel.last, '/p9'),
            ],
          ),
        );
    final rels = merged.links.map((l) => l.rel);
    expect(rels, contains(CatalogLinkRel.previous));
    expect(rels, contains(CatalogLinkRel.first));
    expect(rels, contains(CatalogLinkRel.last));
  });

  test("a third page replaces page two's previous rather than joining it", () {
    final merged =
        page(
              name: 'Page one',
              entries: [one],
              links: [paging(CatalogLinkRel.next, '/p2')],
            )
            .appendPage(
              page(
                name: 'Page two',
                entries: [two],
                links: [
                  paging(CatalogLinkRel.previous, '/p1'),
                  paging(CatalogLinkRel.next, '/p3'),
                ],
              ),
            )
            .appendPage(
              page(
                name: 'Page three',
                entries: [three],
                links: [paging(CatalogLinkRel.previous, '/p2')],
              ),
            );
    final previous = merged.links.where(
      (l) => l.rel == CatalogLinkRel.previous,
    );
    expect(previous.map((l) => l.href), ['/p2']);
    expect(merged.entries.map((e) => e.id), ['1', '2', '3']);
  });
}
