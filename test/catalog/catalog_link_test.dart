// Ported from fablum's test/features/opds/models/opds_link_test.dart.
//
// The four media-type predicates the donor asserted — `isEpub`, `isEpub3`,
// `isPdf`, `isAudiobook` — do not port: they are the format table, and the app
// owns that as its declared kinds. What ports is the relation set, the
// navigation marker and the published byte size.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

void main() {
  group('isAcquisition', () {
    test('is true for every relation that offers a file', () {
      const offered = [
        CatalogLinkRel.acquisition,
        CatalogLinkRel.acquisitionOpenAccess,
        CatalogLinkRel.acquisitionBuy,
        CatalogLinkRel.acquisitionSample,
      ];
      for (final rel in offered) {
        expect(
          catalogLink(href: '/f', rel: rel).isAcquisition,
          isTrue,
          reason: '$rel offers a file',
        );
      }
    });

    test('is false for every relation that does not', () {
      final others = CatalogLinkRel.values.where(
        (rel) => !rel.name.startsWith('acquisition'),
      );
      for (final rel in others) {
        expect(
          catalogLink(href: '/f', rel: rel).isAcquisition,
          isFalse,
          reason: '$rel offers no file',
        );
      }
    });
  });

  group('isNavigation', () {
    test('is true for every navigating relation', () {
      const navigating = [
        CatalogLinkRel.subsection,
        CatalogLinkRel.collection,
        CatalogLinkRel.related,
      ];
      for (final rel in navigating) {
        expect(catalogLink(href: '/l', rel: rel).isNavigation, isTrue);
      }
    });

    test('is true for a media type declaring kind=navigation', () {
      final link = catalogLink(
        href: '/browse',
        rel: CatalogLinkRel.other,
        type: 'application/x-catalog;kind=navigation',
      );
      expect(link.isNavigation, isTrue);
    });

    test('is true when the media type is spaced out', () {
      final link = catalogLink(
        href: '/browse',
        rel: CatalogLinkRel.other,
        type: 'application/x-catalog; kind=navigation',
      );
      expect(link.isNavigation, isTrue);
    });

    test('is false for a catalog media type that declares no kind', () {
      final link = catalogLink(
        href: '/browse',
        rel: CatalogLinkRel.other,
        type: 'application/x-catalog',
      );
      expect(link.isNavigation, isFalse);
    });

    test('is false for a link that offers a file', () {
      expect(catalogLink(href: '/f').isNavigation, isFalse);
    });
  });

  group('length', () {
    test('carries the byte size the source published', () {
      expect(catalogLink(href: '/f', length: 561102).length, 561102);
    });

    test('is null when the source published none', () {
      expect(catalogLink(href: '/f').length, isNull);
    });
  });

  test('the relation set is the seventeen a response can carry', () {
    expect(CatalogLinkRel.values, hasLength(17));
    expect(CatalogLinkRel.values.last, CatalogLinkRel.other);
  });
}
