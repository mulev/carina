// Ported from fablum's test/features/opds/models/opds_capabilities_test.dart.
//
// Two changes of vocabulary run through every case: the donor's content-type
// enum becomes the app's declared kind ids, and the dialect becomes an opaque
// string carina stores and never reads. The questions each case asks are the
// donor's.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_feed_builders.dart';

void main() {
  group('stranger', () {
    const record = CatalogCapabilities.stranger;

    test('answers every question the careful way', () {
      expect(record.sourceDialect, isNull);
      expect(record.languageQueryToken, isNull);
      expect(record.languageIndexUrl, isNull);
      expect(record.languageCodes, isEmpty);
      expect(record.kinds, isEmpty);
      expect(record.kindQueryTokens, isEmpty);
      expect(record.kindsAreRecorded, isFalse);
      expect(record.primaryWayIn, isNull);
      expect(record.searchTemplate, isNull);
      expect(record.searchExamples, isEmpty);
      expect(record.authKind, isNull);
      expect(record.requestTimeout, const Duration(seconds: 12));
    });

    test('every derived answer is false', () {
      expect(record.hasLanguageMechanism, isFalse);
      expect(record.answersLanguage, isFalse);
      expect(record.answersKind, isFalse);
    });
  });

  group('derived answers', () {
    test('answersLanguage follows the token, not the index', () {
      const withIndex = CatalogCapabilities(languageIndexUrl: '/languages');
      expect(withIndex.hasLanguageMechanism, isTrue);
      expect(withIndex.answersLanguage, isFalse);

      const withToken = CatalogCapabilities(languageQueryToken: 'l.');
      expect(withToken.hasLanguageMechanism, isTrue);
      expect(withToken.answersLanguage, isTrue);
    });

    test('answersKind follows kindQueryTokens', () {
      const none = CatalogCapabilities(kinds: {'audiobook'});
      expect(none.answersKind, isFalse);

      const token = CatalogCapabilities(
        kindQueryTokens: {'audiobook': 'cat.audio'},
      );
      expect(token.answersKind, isTrue);
    });
  });

  group('offersEntry', () {
    final soundOnly = catalogEntry(
      id: 'audio',
      links: [catalogLink(href: '/a', type: 'application/audiobook+zip')],
    );
    final textOnly = catalogEntry(
      id: 'text',
      links: [catalogLink(href: '/t', type: 'application/epub+zip')],
    );
    final mixed = catalogEntry(
      id: 'both',
      links: [
        catalogLink(href: '/a', type: 'application/audiobook+zip'),
        catalogLink(href: '/t', type: 'application/epub+zip'),
      ],
    );
    final silent = catalogEntry(
      id: 'silent',
      links: [catalogNavigationLink(href: '/page')],
    );
    const recorded = CatalogCapabilities(
      kinds: {'epub'},
      kindsAreRecorded: true,
    );

    test('drops a row whose only kind the record does not list', () {
      expect(recorded.offersEntry(soundOnly, kindsOf: donorKindsOf), isFalse);
    });

    test('keeps a row carrying a kind the record lists', () {
      expect(recorded.offersEntry(textOnly, kindsOf: donorKindsOf), isTrue);
    });

    test('keeps a row that declares no kind at all', () {
      expect(recorded.offersEntry(silent, kindsOf: donorKindsOf), isTrue);
    });

    test('keeps a mixed row: one of its kinds is on offer', () {
      expect(recorded.offersEntry(mixed, kindsOf: donorKindsOf), isTrue);
    });

    test('keeps everything where the kinds were never recorded', () {
      const stranger = CatalogCapabilities.stranger;
      expect(stranger.offersEntry(soundOnly, kindsOf: donorKindsOf), isTrue);
    });
  });

  group('encode and fromStoredJson', () {
    const full = CatalogCapabilities(
      sourceDialect: 'a-dialect',
      languageQueryToken: 'l.',
      languageIndexUrl: '/languages',
      languageCodes: ['en', 'fr'],
      kinds: {'audiobook', 'epub'},
      kindQueryTokens: {'audiobook': 'cat.audio'},
      kindsAreRecorded: true,
      primaryWayIn: '/popular',
      searchTemplate: '/search?q={searchTerms}',
      searchExamples: ['austen', 'verne'],
      authKind: 'basic',
      requestTimeout: Duration(seconds: 30),
    );

    test('round-trips every field', () {
      final read = CatalogCapabilities.fromStoredJson(full.encode());
      expect(read.sourceDialect, 'a-dialect');
      expect(read.languageQueryToken, 'l.');
      expect(read.languageIndexUrl, '/languages');
      expect(read.languageCodes, ['en', 'fr']);
      expect(read.kinds, {'audiobook', 'epub'});
      expect(read.kindQueryTokens, {'audiobook': 'cat.audio'});
      expect(read.kindsAreRecorded, isTrue);
      expect(read.primaryWayIn, '/popular');
      expect(read.searchTemplate, '/search?q={searchTerms}');
      expect(read.searchExamples, ['austen', 'verne']);
      expect(read.authKind, 'basic');
      expect(read.requestTimeout, const Duration(seconds: 30));
    });

    test('two equal records encode to the same bytes', () {
      const other = CatalogCapabilities(
        kinds: {'epub', 'audiobook'},
        kindQueryTokens: {'audiobook': 'cat.audio'},
      );
      const same = CatalogCapabilities(
        kinds: {'audiobook', 'epub'},
        kindQueryTokens: {'audiobook': 'cat.audio'},
      );
      expect(other.encode(), same.encode());
    });

    test('unreadable documents all read back as the stranger', () {
      const stranger = CatalogCapabilities.stranger;
      for (final source in <String?>[
        null,
        '',
        'not json',
        '[1,2,3]',
        '"a string"',
        '{"schema":99}',
        '{}',
      ]) {
        expect(
          CatalogCapabilities.fromStoredJson(source).encode(),
          stranger.encode(),
          reason: 'document: $source',
        );
      }
    });

    test('drops the collection members it cannot read', () {
      const document =
          '{"schema":${CatalogCapabilities.schema},'
          '"languageCodes":["en",7],'
          '"kinds":"not a list",'
          '"kindQueryTokens":{"epub":9,"audiobook":"cat.audio"},'
          '"timeoutMs":null}';
      final read = CatalogCapabilities.fromStoredJson(document);
      expect(read.languageCodes, ['en']);
      expect(read.kinds, isEmpty);
      expect(read.kindQueryTokens, {'audiobook': 'cat.audio'});
      expect(read.kindsAreRecorded, isFalse);
      expect(read.requestTimeout, const Duration(seconds: 12));
    });

    test('a scalar of the wrong type makes the whole document a stranger', () {
      const document =
          '{"schema":${CatalogCapabilities.schema},'
          '"kindsAreRecorded":"yes"}';
      expect(
        CatalogCapabilities.fromStoredJson(document).encode(),
        CatalogCapabilities.stranger.encode(),
      );
    });
  });

  group('a document written before the extraction', () {
    // The donor's own bytes: keys and order as fablum's shipped
    // `OpdsCapabilities.toJson` wrote them (fablum@3eb75a2e:
    // lib/features/opds/models/opds_capabilities.dart:140-162). The extraction
    // renamed two of them — `dialect` became `sourceDialect`, `booksWayIn`
    // became `primaryWayIn` — and renumbered the document.
    const donor =
        '{"schema":2,'
        '"dialect":"gutenberg",'
        '"languageQueryToken":"l.",'
        '"languageIndexUrl":null,'
        '"languageCodes":["en","fr"],'
        '"kinds":["epub","audio"],'
        '"kindQueryTokens":{"audio":"cat.audio"},'
        '"kindsAreRecorded":true,'
        '"booksWayIn":"/ebooks/search/?sort_order=downloads",'
        '"searchTemplate":"/ebooks/search.opds/?query={searchTerms}",'
        '"searchExamples":["austen","verne"],'
        '"authKind":null,'
        '"timeoutMs":30000}';

    test('keeps every answer the source paid for', () {
      final read = CatalogCapabilities.fromStoredJson(donor);
      expect(read.requestTimeout, const Duration(seconds: 30));
      expect(read.languageCodes, ['en', 'fr']);
      expect(read.searchTemplate, '/ebooks/search.opds/?query={searchTerms}');
      expect(read.languageQueryToken, 'l.');
      expect(read.languageIndexUrl, isNull);
      expect(read.searchExamples, ['austen', 'verne']);
      expect(read.authKind, isNull);
      // Opaque ids, stored by the app and handed back as they were stored.
      expect(read.kinds, {'epub', 'audio'});
      expect(read.kindQueryTokens, {'audio': 'cat.audio'});
      expect(read.kindsAreRecorded, isTrue);
      // The two renamed keys.
      expect(read.sourceDialect, 'gutenberg');
      expect(read.primaryWayIn, '/ebooks/search/?sort_order=downloads');
    });

    test("carina's own version 1 still reads", () {
      const first =
          '{"schema":1,'
          '"sourceDialect":"standard",'
          '"languageCodes":["de"],'
          '"kinds":["epub"],'
          '"kindsAreRecorded":true,'
          '"primaryWayIn":"/popular",'
          '"searchTemplate":"/search?q={searchTerms}",'
          '"timeoutMs":20000}';
      final read = CatalogCapabilities.fromStoredJson(first);
      expect(read.sourceDialect, 'standard');
      expect(read.primaryWayIn, '/popular');
      expect(read.languageCodes, ['de']);
      expect(read.kinds, {'epub'});
      expect(read.searchTemplate, '/search?q={searchTerms}');
      expect(read.requestTimeout, const Duration(seconds: 20));
    });

    test(
      "the donor's version 1 is a stranger: its kinds mean something else",
      () {
        // fablum 3.0.x numbered its own document 1 as well, and the bump to 2
        // was made because "documents written against schema 1 declare kinds
        // that phases 6 to 8 changed the meaning of" (fablum@b5ec1c4af). Its
        // key names are the tell: `dialect` is written by no carina document.
        const older =
            '{"schema":1,'
            '"dialect":"gutenberg",'
            '"languageQueryToken":"l.",'
            '"languageIndexUrl":null,'
            '"languageCodes":["en"],'
            '"kinds":["epub","audio"],'
            '"kindQueryTokens":{},'
            '"kindsAreRecorded":true,'
            '"perBookPagesAffordable":true,'
            '"booksWayIn":"/ebooks/search/?sort_order=downloads",'
            '"searchTemplate":"/ebooks/search.opds/?query={searchTerms}",'
            '"searchExamples":[],'
            '"authKind":null,'
            '"timeoutMs":30000,'
            '"audioDirectoryPath":null}';
        expect(
          CatalogCapabilities.fromStoredJson(older).encode(),
          CatalogCapabilities.stranger.encode(),
        );
      },
    );
  });

  group('copyWith', () {
    test('replaces only what it is given', () {
      const record = CatalogCapabilities(
        languageQueryToken: 'l.',
        languageCodes: ['en'],
        primaryWayIn: '/popular',
      );
      final next = record.copyWith(languageCodes: ['en', 'fr']);
      expect(next.languageCodes, ['en', 'fr']);
      expect(next.languageQueryToken, 'l.');
      expect(next.primaryWayIn, '/popular');
    });

    test('with no arguments encodes identically', () {
      const record = CatalogCapabilities(languageQueryToken: 'l.');
      expect(record.copyWith().encode(), record.encode());
    });
  });

  group('refreshedFrom', () {
    CatalogFeed rootWith(List<CatalogEntry> entries) =>
        catalogFeed(entries: entries);

    test('takes the dialect that actually read the response', () {
      final next = CatalogCapabilities.stranger.refreshedFrom(
        rootWith(const []),
        kindsOf: donorKindsOf,
        parsedWith: 'a-dialect',
      );
      expect(next.sourceDialect, 'a-dialect');
    });

    test('widens kinds and language codes, and never drops one', () {
      const record = CatalogCapabilities(kinds: {'pdf'}, languageCodes: ['pt']);
      final next = record.refreshedFrom(
        rootWith([
          catalogEntry(
            id: 'a',
            language: 'fr',
            links: [catalogLink(href: '/a', type: 'application/epub+zip')],
          ),
        ]),
        kindsOf: donorKindsOf,
      );
      expect(next.kinds, {'pdf', 'epub'});
      expect(next.languageCodes, ['pt', 'fr']);
    });

    test('a row the record declines widens nothing', () {
      // Main re-derived the record from the feed it had already filtered
      // (`opds_service.dart:188-196` at fablum's 3eb75a2e), so a declined row
      // put neither its kind nor its language into the record. Reading the
      // languages off every row offers the reader a language no listed book
      // has.
      const record = CatalogCapabilities(
        kinds: {'epub'},
        kindsAreRecorded: true,
        languageCodes: ['en'],
      );
      final next = record.refreshedFrom(
        rootWith([
          catalogEntry(
            id: 'audio',
            language: 'de',
            links: [catalogLink(href: '/a', type: 'application/audiobook+zip')],
          ),
          catalogEntry(id: 'silent', language: 'en'),
        ]),
        kindsOf: donorKindsOf,
      );
      expect(next.languageCodes, ['en']);
      expect(next.kinds, {'epub'});
    });

    test('leaves kindsAreRecorded exactly as it found it', () {
      const record = CatalogCapabilities(kindsAreRecorded: true);
      final next = record.refreshedFrom(
        rootWith(const []),
        kindsOf: donorKindsOf,
      );
      expect(next.kindsAreRecorded, isTrue);
    });

    test('takes primaryWayIn from the first acquisition way in', () {
      final next = CatalogCapabilities.stranger.refreshedFrom(
        rootWith([
          catalogEntry(
            id: 'authors',
            links: [
              catalogLink(
                href: '/authors',
                rel: CatalogLinkRel.subsection,
                type: 'application/x-catalog;kind=navigation',
              ),
            ],
          ),
          catalogEntry(
            id: 'popular',
            links: [
              catalogLink(
                href: '/popular',
                rel: CatalogLinkRel.subsection,
                type: 'application/x-catalog;kind=acquisition',
              ),
            ],
          ),
        ]),
        kindsOf: donorKindsOf,
      );
      expect(next.primaryWayIn, '/popular');
    });

    test('leaves primaryWayIn null on a root that marks none', () {
      final next = CatalogCapabilities.stranger.refreshedFrom(
        rootWith([
          catalogEntry(
            id: 'a',
            links: [catalogNavigationLink(href: '/x')],
          ),
        ]),
        kindsOf: donorKindsOf,
      );
      expect(next.primaryWayIn, isNull);
    });

    test('never overwrites a primaryWayIn the record already carries', () {
      const record = CatalogCapabilities(primaryWayIn: '/kept');
      final next = record.refreshedFrom(
        rootWith([
          catalogEntry(
            id: 'popular',
            links: [
              catalogLink(
                href: '/popular',
                rel: CatalogLinkRel.subsection,
                type: 'application/x-catalog;kind=acquisition',
              ),
            ],
          ),
        ]),
        kindsOf: donorKindsOf,
      );
      expect(next.primaryWayIn, '/kept');
    });

    test('carries the answers no single response can re-derive', () {
      const record = CatalogCapabilities(
        languageQueryToken: 'l.',
        searchTemplate: '/search?q={searchTerms}',
        authKind: 'basic',
        requestTimeout: Duration(seconds: 30),
      );
      final next = record.refreshedFrom(
        rootWith(const []),
        kindsOf: donorKindsOf,
      );
      expect(next.languageQueryToken, 'l.');
      expect(next.searchTemplate, '/search?q={searchTerms}');
      expect(next.authKind, 'basic');
      expect(next.requestTimeout, const Duration(seconds: 30));
    });
  });

  test('the registry is what turns a recorded id back into a kind', () {
    const record = CatalogCapabilities(kinds: {'epub', 'cbz'});
    expect([
      for (final id in record.kinds) fablumKinds.byId(id),
    ], contains(epubKind));
    expect(fablumKinds.byId('cbz'), isNull);
  });
}
