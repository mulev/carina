// Ported whole from fablum's
// test/features/opds/state/catalog_session_test.dart.
import 'package:carina/catalog.dart';
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';
  const other = 'https://other.test/front';

  CatalogPlace placeAt(String url, {String? language, ItemKind? kind}) =>
      CatalogPlace(
        crumbs: [
          const CatalogCrumb(url: front, title: 'A source'),
          CatalogCrumb(url: url, title: 'A shelf', summary: '18 items'),
        ],
        offset: 240,
        language: language,
        kind: kind,
      );

  test('a source this process never opened has no place', () {
    expect(CatalogSession().placeFor(front), isNull);
  });

  test('a remembered place reads back with all five fields', () {
    final item = catalogEntry(id: 'open');
    final session = CatalogSession()
      ..remember(
        front,
        CatalogPlace(
          crumbs: [const CatalogCrumb(url: front, title: 'A source')],
          offset: 120,
          language: 'fr',
          kind: epubKind,
          openItem: item,
        ),
      );
    final place = session.placeFor(front)!;
    expect(place.crumbs.single.url, front);
    expect(place.offset, 120);
    expect(place.language, 'fr');
    expect(place.kind, epubKind);
    expect(place.openItem, item);
  });

  test('a place opens unanswered, unscrolled and with no open item', () {
    const place = CatalogPlace(crumbs: []);
    expect(place.offset, 0);
    expect(place.language, isNull);
    expect(place.kind, isNull);
    expect(place.openItem, isNull);
  });

  test('two sources keep separate places, crumbs included', () {
    final session = CatalogSession()
      ..remember(front, placeAt('/shelf'))
      ..remember(other, placeAt('/other-shelf'));
    expect(session.placeFor(front)!.crumbs.last.url, '/shelf');
    expect(session.placeFor(other)!.crumbs.last.url, '/other-shelf');
  });

  test('the two answers round-trip per source', () {
    final session = CatalogSession()
      ..remember(front, placeAt('/shelf', language: 'fr', kind: epubKind))
      ..remember(other, placeAt('/other-shelf'));
    expect(session.placeFor(front)!.language, 'fr');
    expect(session.placeFor(front)!.kind, epubKind);
    expect(session.placeFor(other)!.language, isNull);
    expect(session.placeFor(other)!.kind, isNull);
  });

  test('remembering twice replaces the place outright', () {
    final session = CatalogSession()
      ..remember(front, placeAt('/shelf', language: 'fr'))
      ..remember(front, placeAt('/other'));
    expect(session.placeFor(front)!.crumbs.last.url, '/other');
    expect(session.placeFor(front)!.language, isNull);
  });

  test("a second session sees none of the first one's places", () {
    CatalogSession().remember(front, placeAt('/shelf'));
    expect(CatalogSession().placeFor(front), isNull);
  });
}
