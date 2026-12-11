// Ported from fablum's test/features/opds/models/opds_filter_offer_test.dart.
//
// The donor's no-PDF footnote group does not port: naming a format is the
// app's, so the footnote became the picker's app-supplied argument. What the
// record says — `kindsAreRecorded` — still ports, because that is the
// condition the app draws its own footnote on.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry row(String id, {String? type}) => catalogEntry(
    id: id,
    links: [
      if (type != null)
        catalogLink(href: '/$id', type: type)
      else
        catalogNavigationLink(href: '/$id'),
    ],
  );

  CatalogFilterOffer offerOver({
    required CatalogCapabilities capabilities,
    List<CatalogEntry> entries = const [],
  }) => CatalogFilterOffer.from(
    capabilities: capabilities,
    entries: entries,
    kinds: fablumKinds,
    kindsOf: donorKindsOf,
  );

  group('a source whose record answers', () {
    test('draws the language pill from the record, not from the rows', () {
      final offer = offerOver(
        capabilities: const CatalogCapabilities(
          languageQueryToken: 'l.',
          languageCodes: ['en', 'fr', 'nl'],
        ),
        entries: [row('a'), row('b')],
      );
      expect(offer.languageMechanism, CatalogFilterMechanism.source);
      expect(offer.drawsLanguagePill, isTrue);
      expect(offer.languageCodes, ['en', 'fr', 'nl']);
    });

    test('offers a kind it holds a token for, and says the source answers', () {
      final offer = offerOver(
        capabilities: const CatalogCapabilities(
          kinds: {'epub', 'audiobook'},
          kindQueryTokens: {'audiobook': 'cat.audio'},
          kindsAreRecorded: true,
        ),
        entries: [row('a', type: 'application/epub+zip')],
      );
      expect(offer.kinds, [epubKind, audiobookKind]);
      expect(offer.kindMechanism, CatalogFilterMechanism.source);
      expect(
        offer.mechanismForKind(audiobookKind),
        CatalogFilterMechanism.source,
      );
      expect(offer.mechanismForKind(epubKind), CatalogFilterMechanism.rows);
      expect(offer.kindsAreRecorded, isTrue);
    });

    test('a kind no row carries is not offered, token or no token', () {
      final offer = offerOver(
        capabilities: const CatalogCapabilities(
          kinds: {'pdf'},
          kindQueryTokens: {'audiobook': 'cat.audio'},
        ),
        entries: [row('a', type: 'application/epub+zip')],
      );
      // Nothing can answer for PDF, and nothing says this source holds an
      // audiobook — a token on its own is a syntax, not a stock list.
      expect(offer.mechanismForKind(pdfKind), CatalogFilterMechanism.none);
      expect(
        offer.mechanismForKind(audiobookKind),
        CatalogFilterMechanism.source,
      );
      expect(offer.kinds, [epubKind]);
    });
  });

  group('a question with one answer is not asked', () {
    test('one kind is not drawn, though the mechanism answers it', () {
      final offer = offerOver(
        capabilities: CatalogCapabilities.stranger,
        entries: [row('a', type: 'application/epub+zip')],
      );
      expect(offer.kinds, [epubKind]);
      expect(offer.drawsKindPill, isFalse);
    });

    test('two kinds are drawn', () {
      final offer = offerOver(
        capabilities: CatalogCapabilities.stranger,
        entries: [
          row('a', type: 'application/epub+zip'),
          row('b', type: 'application/pdf'),
        ],
      );
      expect(offer.kinds, [epubKind, pdfKind]);
      expect(offer.drawsKindPill, isTrue);
    });

    test('one language code is not drawn, two are', () {
      const one = CatalogCapabilities(
        languageQueryToken: 'l.',
        languageCodes: ['en'],
      );
      expect(offerOver(capabilities: one).drawsLanguagePill, isFalse);

      const two = CatalogCapabilities(
        languageQueryToken: 'l.',
        languageCodes: ['en', 'fr'],
      );
      expect(offerOver(capabilities: two).drawsLanguagePill, isTrue);
    });

    test('a code the record repeats is still one answer', () {
      const repeated = CatalogCapabilities(
        languageQueryToken: 'l.',
        languageCodes: ['en', 'en'],
      );
      expect(offerOver(capabilities: repeated).drawsLanguagePill, isFalse);
    });
  });

  group('a source nothing is known about', () {
    test('asks no language question and offers what the rows declare', () {
      final offer = offerOver(
        capabilities: CatalogCapabilities.stranger,
        entries: [
          row('a', type: 'application/epub+zip'),
          row('b', type: 'application/audiobook+zip'),
        ],
      );
      expect(offer.languageMechanism, CatalogFilterMechanism.none);
      expect(offer.drawsLanguagePill, isFalse);
      expect(offer.kinds, [epubKind, audiobookKind]);
      expect(offer.kindMechanism, CatalogFilterMechanism.rows);
    });

    test('with nothing on screen it draws no pill at all', () {
      final offer = offerOver(capabilities: CatalogCapabilities.stranger);
      expect(offer.drawsKindPill, isFalse);
      expect(offer.drawsLanguagePill, isFalse);
      expect(offer.kindMechanism, CatalogFilterMechanism.none);
    });
  });

  test('a kind the app never declared is never offered', () {
    final offer = CatalogFilterOffer.from(
      capabilities: const CatalogCapabilities(
        kinds: {'cbz'},
        kindQueryTokens: {'cbz': 'cat.comic'},
      ),
      entries: const [],
      kinds: fablumKinds,
      kindsOf: donorKindsOf,
    );
    expect(offer.kinds, isEmpty);
    expect(offer.drawsKindPill, isFalse);
  });

  test('kinds come out in the order the app declared them', () {
    final offer = CatalogFilterOffer.from(
      capabilities: const CatalogCapabilities(
        kinds: {'divina', 'epub', 'cbz'},
        kindsAreRecorded: true,
      ),
      entries: [
        row('a', type: 'application/divina+zip'),
        row('b', type: 'application/epub+zip'),
        row('c', type: 'application/vnd.comicbook+zip'),
      ],
      kinds: komiroKinds,
      kindsOf: kindsOfVia(komiroKinds),
    );
    expect(offer.kinds, [epubKind, cbzKind, divinaKind]);
  });
}
