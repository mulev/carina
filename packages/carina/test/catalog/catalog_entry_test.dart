// Ported from the OpdsEntry groups of fablum's
// test/features/opds/models/opds_feed_test.dart.
//
// The `downloadLink`, `downloadableLinks`, `chosenDownloadLink` and
// `isBookEntry` groups do not port: a format preference table and an address
// pattern are the app's and the dialect's. What replaces them is one
// assertion that every variant a source published survives, because that is
// the rule hiding two of three editions would break.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

void main() {
  group('coverUrl', () {
    test('is the first artwork link, in the order the source listed it', () {
      final entry = catalogEntry(
        id: 'a',
        links: [
          catalogLink(href: '/small.jpg', rel: CatalogLinkRel.thumbnail),
          catalogLink(href: '/big.jpg', rel: CatalogLinkRel.image),
        ],
      );
      expect(entry.coverUrl, '/small.jpg');
    });

    test('is null when the source published no artwork', () {
      final entry = catalogEntry(
        id: 'a',
        links: [catalogLink(href: '/f')],
      );
      expect(entry.coverUrl, isNull);
    });
  });

  group('acquisitionLinks', () {
    test('keeps every variant the source published, in its order', () {
      final entry = catalogEntry(
        id: 'a',
        links: [
          catalogLink(href: '/v1', title: 'with pictures'),
          catalogLink(href: '/v2', title: 'without pictures'),
          catalogLink(href: '/v3', rel: CatalogLinkRel.acquisitionBuy),
        ],
      );
      expect(entry.acquisitionLinks.map((l) => l.href), ['/v1', '/v2', '/v3']);
    });

    test('drops the links that offer nothing', () {
      final entry = catalogEntry(
        id: 'a',
        links: [
          catalogLink(href: '/cover', rel: CatalogLinkRel.image),
          catalogNavigationLink(href: '/shelf'),
          catalogLink(href: '/f'),
        ],
      );
      expect(entry.acquisitionLinks.map((l) => l.href), ['/f']);
    });

    test('is empty for a row that offers nothing', () {
      expect(catalogEntry(id: 'a').acquisitionLinks, isEmpty);
      expect(entryOffersAcquisition(catalogEntry(id: 'a')), isFalse);
    });
  });

  group('navigationLink', () {
    test('is the first link that navigates', () {
      final entry = catalogEntry(
        id: 'a',
        links: [
          catalogLink(href: '/f'),
          catalogNavigationLink(href: '/shelf'),
          catalogNavigationLink(href: '/other'),
        ],
      );
      expect(entry.navigationLink?.href, '/shelf');
      expect(entry.isNavigationEntry, isTrue);
    });

    test('is null when no link navigates', () {
      final entry = catalogEntry(
        id: 'a',
        links: [catalogLink(href: '/f')],
      );
      expect(entry.navigationLink, isNull);
      expect(entry.isNavigationEntry, isFalse);
    });

    test('a row typed kind=navigation with no relation is a folder', () {
      final entry = catalogEntry(
        id: 'a',
        links: [
          catalogLink(
            href: '/browse',
            rel: CatalogLinkRel.other,
            type: 'application/x-catalog;kind=navigation',
          ),
        ],
      );
      expect(entry.isNavigationEntry, isTrue);
    });
  });

  group('opensInSource', () {
    const origin = 'https://source.test/front';

    CatalogEntry folderAt(String href) => catalogEntry(
      id: 'a',
      links: [catalogNavigationLink(href: href)],
    );

    test("is true on the source's own origin", () {
      expect(
        folderAt('https://source.test/shelf').opensInSource(origin),
        isTrue,
      );
    });

    test('is false for a row that leads to another host', () {
      expect(
        folderAt('https://elsewhere.test/page').opensInSource(origin),
        isFalse,
      );
    });

    test('is false for a scheme downgrade', () {
      expect(
        folderAt('http://source.test/shelf').opensInSource(origin),
        isFalse,
      );
    });

    test('is false when the row is not a folder', () {
      final entry = catalogEntry(
        id: 'a',
        links: [catalogLink(href: '/f')],
      );
      expect(entry.opensInSource(origin), isFalse);
    });
  });

  group('ways out', () {
    test('relatedLinks is the ones the source titled', () {
      final entry = catalogEntry(
        id: 'a',
        links: [
          catalogLink(
            href: '/by/austen',
            rel: CatalogLinkRel.related,
            title: 'By Austen, Jane',
          ),
          catalogLink(href: '/untitled', rel: CatalogLinkRel.related),
          catalogLink(
            href: '/blank',
            rel: CatalogLinkRel.related,
            title: '   ',
          ),
        ],
      );
      expect(entry.relatedLinks.map((l) => l.href), ['/by/austen']);
    });

    test('wayOutFor finds the subject the source published a list for', () {
      final entry = catalogEntry(
        id: 'a',
        links: [
          catalogLink(
            href: '/on/love',
            rel: CatalogLinkRel.related,
            title: 'On Love stories',
          ),
        ],
        subjects: [catalogSubject('Love stories')],
      );
      expect(entry.wayOutFor(catalogSubject('Love stories'))?.href, '/on/love');
    });

    test('never answers for apparatus or an empty term', () {
      final entry = catalogEntry(
        id: 'a',
        links: [
          catalogLink(
            href: '/on/text',
            rel: CatalogLinkRel.related,
            title: 'On Text',
          ),
        ],
      );
      expect(entry.wayOutFor(catalogSubject('Text', isSubject: false)), isNull);
      expect(entry.wayOutFor(catalogSubject('   ')), isNull);
    });

    test('answers nothing where the source titled it otherwise', () {
      final entry = catalogEntry(
        id: 'a',
        links: [
          catalogLink(
            href: '/on/love',
            rel: CatalogLinkRel.related,
            title: 'More like this',
          ),
        ],
      );
      expect(entry.wayOutFor(catalogSubject('Love stories')), isNull);
    });
  });

  group('what the source filed the row under', () {
    test('subjectLabels keeps subjects and drops apparatus', () {
      final entry = catalogEntry(
        id: 'a',
        subjects: [
          catalogSubject('Love stories'),
          catalogSubject('England -- Fiction', label: 'England, in fiction'),
          catalogSubject('PR', label: 'A shelf code', isSubject: false),
        ],
      );
      expect(entry.subjectLabels, ['Love stories', 'England, in fiction']);
    });

    test('is empty when the source filed the row under nothing', () {
      expect(catalogEntry(id: 'a').subjectLabels, isEmpty);
    });
  });

  group('merged members and language', () {
    test('default to nothing', () {
      final entry = catalogEntry(id: 'a');
      expect(entry.mergedMembers, isEmpty);
      expect(entry.language, isNull);
    });

    test('round-trip what they were given', () {
      final member = catalogEntry(id: 'b');
      final entry = catalogEntry(
        id: 'a',
        language: 'nl',
        mergedMembers: [member],
      );
      expect(entry.language, 'nl');
      expect(entry.mergedMembers, [member]);
    });
  });

  test('withLinks keeps every other field and takes the id it is given', () {
    final entry = catalogEntry(
      id: 'row',
      title: 'An item',
      author: 'Austen, Jane',
      summary: '18 items',
      descriptionMarkup: '<p>Markup</p>',
      descriptionDetailsMarkup: '<p>More</p>',
      subjects: [catalogSubject('Love stories')],
      language: 'en',
      links: [catalogLink(href: '/one')],
    );
    final merged = entry.withLinks([
      ...entry.links,
      catalogLink(href: '/two'),
    ], id: 'detail');

    expect(merged.id, 'detail');
    expect(merged.title, entry.title);
    expect(merged.author, entry.author);
    expect(merged.summary, entry.summary);
    expect(merged.descriptionMarkup, entry.descriptionMarkup);
    expect(merged.descriptionDetailsMarkup, entry.descriptionDetailsMarkup);
    expect(merged.subjects, entry.subjects);
    expect(merged.language, entry.language);
    expect(merged.links.map((l) => l.href), ['/one', '/two']);
    expect(entry.withLinks(const []).id, 'row');
  });
}
