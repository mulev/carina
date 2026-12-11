// Ported from fablum's test/features/opds/services/opds_service_test.dart.
//
// Three seams of the donor do not travel. Its mockito `mocks.mocks.dart`,
// its `sqflite` repository and its `BookDownloadService` all belong to an
// app: carina's source is constructor-injected, keeps no record and acquires
// nothing, so the whole harness here is one `MockClient` and the record the
// caller passes in. The donor's capability-write groups become assertions on
// the record `probe` returns, and its `downloadAndImportBook`,
// `checkAvailability` and `debugForcedError` groups are gone with the members
// they tested.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:carina/utils.dart';
import 'package:carina/opds.dart';
import 'package:carina/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'opds_fixture_catalog.dart';
import 'second_entry_dialect.dart';

const _userAgent = 'CarinaTest/1.0 (+https://example.test/)';
const _catalog = 'https://source.test/opds';

/// A feed two readings disagree about: a second dialect takes the author out
/// of `<content>` and spells the title its own way, the standard one does
/// neither. The row declares its language, so a case about a record widening
/// needs no catalog's quirk to prove one.
const _dialectSensitiveFeed = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom"
      xmlns:dcterms="http://purl.org/dc/terms/">
  <id>urn:uuid:test</id>
  <title>Test Catalog</title>
  <entry>
    <id>urn:x:22946:0</id>
    <title>Majoor Frans (Dutch)</title>
    <content type="text">Jane Austen</content>
    <dcterms:language>nl</dcterms:language>
  </entry>
</feed>''';

/// A feed whose one row offers an EPUB, for the record's kinds.
const _epubFeed = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Catalog</title>
  <entry>
    <id>urn:x:1</id>
    <title>A book</title>
    <link rel="http://opds-spec.org/acquisition"
          type="application/epub+zip" href="https://source.test/1.epub"/>
  </entry>
</feed>''';

/// A feed whose EPUB row declares German and whose link-less row declares
/// English, for a record that offers neither EPUB nor German.
const _declinedLanguageFeed = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom"
      xmlns:dcterms="http://purl.org/dc/terms/">
  <id>urn:uuid:test</id>
  <title>Test Catalog</title>
  <entry>
    <id>urn:x:1</id>
    <title>A book</title>
    <dcterms:language>de</dcterms:language>
    <link rel="http://opds-spec.org/acquisition"
          type="application/epub+zip" href="https://source.test/1.epub"/>
  </entry>
  <entry>
    <id>urn:x:2</id>
    <title>A shelf</title>
    <dcterms:language>en</dcterms:language>
  </entry>
</feed>''';

/// An app that reads one kind off a link's media type, which is all carina
/// ever sees of an app's registry.
Set<String> _epubKinds(CatalogEntry entry) => {
  for (final link in entry.acquisitionLinks)
    if (link.type?.contains('epub') ?? false) 'epub',
};

String _feedWithEntries(int count) =>
    '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Catalog</title>
${[for (var i = 0; i < count; i++) '  <entry><id>urn:x:$i</id><title>Entry $i</title></entry>'].join('\n')}
</feed>''';

/// Answers only when its abort trigger fires, which is how the service's own
/// deadline becomes observable (`test/services/http_service_abort_test.dart`).
class _AbortHonouringClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    final completer = Completer<http.StreamedResponse>();
    if (request case http.Abortable(:final abortTrigger?)) {
      abortTrigger.whenComplete(
        () =>
            completer.completeError(http.RequestAbortedException(request.url)),
      );
    }
    return completer.future;
  }
}

void main() {
  setUpAll(CarinaLogger.enableTestMode);

  late List<http.Request> sent;

  /// A source answering every address with [body] under [status].
  OpdsCatalogSource sourceAnswering(
    String body, {
    int status = 200,
    Map<String, OpdsEntryDialect> dialects = OpdsCatalogSource.defaultDialects,
    Duration cacheTtl = const Duration(minutes: 5),
  }) => OpdsCatalogSource(
    http: HttpService(
      userAgent: _userAgent,
      httpClient: MockClient((request) async {
        sent.add(request);
        return http.Response(body, status);
      }),
    ),
    dialects: dialects,
    cacheTtl: cacheTtl,
  );

  setUp(() => sent = []);

  group('fetch', () {
    test('reads the body the catalog sent', () async {
      final feed = await sourceAnswering(
        _dialectSensitiveFeed,
      ).fetch(Uri.parse(_catalog));

      expect(feed.title, 'Test Catalog');
      expect(feed.entries, hasLength(1));
    });

    test('asks for a feed, in the words OPDS uses', () async {
      await sourceAnswering(_dialectSensitiveFeed).fetch(Uri.parse(_catalog));

      expect(sent.single.headers['Accept'], contains('application/atom+xml'));
      expect(sent.single.headers['User-Agent'], _userAgent);
    });

    test('a status becomes the ending it names', () async {
      final endings = <int, Matcher>{
        401: isA<CatalogSignInRequiredError>(),
        403: isA<CatalogRefusedError>(),
        404: isA<CatalogGoneError>(),
        410: isA<CatalogGoneError>(),
        429: isA<CatalogBusyError>(),
        500: isA<CatalogBusyError>(),
        503: isA<CatalogBusyError>(),
      };
      for (final MapEntry(key: status, value: ending) in endings.entries) {
        await expectLater(
          sourceAnswering('', status: status).fetch(Uri.parse(_catalog)),
          throwsA(ending),
          reason: 'status $status',
        );
      }
    });

    test('a body no dialect can read is unreadable, never a crash', () async {
      await expectLater(
        sourceAnswering('<not-a-feed').fetch(Uri.parse(_catalog)),
        throwsA(isA<CatalogUnreadableResponseError>()),
      );
    });

    test('nothing reached at all is a network ending', () async {
      final source = OpdsCatalogSource(
        http: HttpService(
          userAgent: _userAgent,
          httpClient: MockClient(
            (request) => throw http.ClientException('no route', request.url),
          ),
        ),
      );

      await expectLater(
        source.fetch(Uri.parse(_catalog)),
        throwsA(isA<CatalogNetworkError>()),
      );
    });

    test('three attempts, then the ending', () async {
      var attempts = 0;
      final source = OpdsCatalogSource(
        http: HttpService(
          userAgent: _userAgent,
          httpClient: MockClient((request) {
            attempts++;
            throw http.ClientException('no route', request.url);
          }),
        ),
      );

      await expectLater(
        source.fetch(Uri.parse(_catalog)),
        throwsA(isA<CatalogNetworkError>()),
      );
      expect(attempts, 3);
    });

    test(
      'waits as long as the record says, not the transport\'s own',
      () async {
        final source = OpdsCatalogSource(
          http: HttpService(
            userAgent: _userAgent,
            httpClient: _AbortHonouringClient(),
          ),
        );
        final started = DateTime.now();

        await expectLater(
          source.fetch(
            Uri.parse(_catalog),
            caps: const CatalogCapabilities(
              requestTimeout: Duration(milliseconds: 20),
            ),
          ),
          throwsA(isA<CatalogNetworkError>()),
        );

        // Three attempts of 20 ms plus the service's own backoff, which is a
        // long way short of its 30-second default.
        expect(
          DateTime.now().difference(started),
          lessThan(const Duration(seconds: 5)),
        );
      },
    );
  });

  group('a successful fetch hands back what the response proved', () {
    test('a language the record did not list widens it', () async {
      // Regression: the record was only ever written at add time, so a root
      // that lists no language — most roots list shelves — kept an empty
      // language set however many Dutch rows the user browsed, and the
      // language filter was never offered.
      final refreshed = <(Uri, CatalogCapabilities)>[];
      final source = OpdsCatalogSource(
        http: HttpService(
          userAgent: _userAgent,
          httpClient: MockClient((request) async {
            sent.add(request);
            return http.Response(_dialectSensitiveFeed, 200);
          }),
        ),
        onCapabilitiesRefreshed: (address, caps) =>
            refreshed.add((address, caps)),
      );

      await source.fetch(
        Uri.parse(_catalog),
        caps: const CatalogCapabilities(sourceDialect: 'standard'),
      );

      expect(refreshed, hasLength(1));
      expect(refreshed.single.$1, Uri.parse(_catalog));
      expect(refreshed.single.$2.languageCodes, ['nl']);
    });

    test('a response that proves nothing new writes nothing', () async {
      final refreshed = <CatalogCapabilities>[];
      final source = OpdsCatalogSource(
        http: HttpService(
          userAgent: _userAgent,
          httpClient: MockClient((request) async {
            sent.add(request);
            return http.Response(_dialectSensitiveFeed, 200);
          }),
        ),
        onCapabilitiesRefreshed: (_, caps) => refreshed.add(caps),
      );

      await source.fetch(
        Uri.parse(_catalog),
        caps: const CatalogCapabilities(
          sourceDialect: 'standard',
          languageCodes: ['nl'],
        ),
      );

      expect(refreshed, isEmpty);
    });

    test('a fetch with no record of its own writes nothing', () async {
      // Widening `stranger` is not widening the app's record: writing it
      // would replace a record holding a search template and a way in with
      // one holding neither.
      final refreshed = <CatalogCapabilities>[];
      final source = OpdsCatalogSource(
        http: HttpService(
          userAgent: _userAgent,
          httpClient: MockClient((request) async {
            sent.add(request);
            return http.Response(_dialectSensitiveFeed, 200);
          }),
        ),
        onCapabilitiesRefreshed: (_, caps) => refreshed.add(caps),
      );

      await source.fetch(Uri.parse(_catalog));

      expect(refreshed, isEmpty);
    });

    test('a kind the record did not list widens it', () async {
      // Carina resolves no kind itself; the app's reader does, and without it
      // a record's kinds could never grow past what the app wrote at add
      // time (`opds_service.dart:188-196` at fablum's 3eb75a2e).
      final refreshed = <CatalogCapabilities>[];
      final source = OpdsCatalogSource(
        http: HttpService(
          userAgent: _userAgent,
          httpClient: MockClient((request) async {
            sent.add(request);
            return http.Response(_epubFeed, 200);
          }),
        ),
        kindsOf: _epubKinds,
        onCapabilitiesRefreshed: (_, caps) => refreshed.add(caps),
      );

      await source.fetch(
        Uri.parse(_catalog),
        caps: const CatalogCapabilities(sourceDialect: 'standard'),
      );

      expect(refreshed.single.kinds, {'epub'});
    });

    test('a kind the record declines is not learned back into it', () async {
      // Main rewrote the record from the feed it had already filtered
      // (`opds_service.dart:188-196`), so a row the record declines cannot
      // put its own kind back into the record by being fetched.
      final refreshed = <CatalogCapabilities>[];
      final source = OpdsCatalogSource(
        http: HttpService(
          userAgent: _userAgent,
          httpClient: MockClient((request) async {
            sent.add(request);
            return http.Response(_epubFeed, 200);
          }),
        ),
        kindsOf: _epubKinds,
        onCapabilitiesRefreshed: (_, caps) => refreshed.add(caps),
      );

      await source.fetch(
        Uri.parse(_catalog),
        caps: const CatalogCapabilities(
          sourceDialect: 'standard',
          kinds: {'audiobook'},
          kindsAreRecorded: true,
        ),
      );

      expect(refreshed, isEmpty);
    });

    test(
      'a language only a declined row declares is not learned back into it',
      () async {
        // The record widens from the rows it offers, so the German of a row
        // no reader is shown must not reach the language picker: picking it
        // would answer with an empty list.
        final refreshed = <CatalogCapabilities>[];
        final source = OpdsCatalogSource(
          http: HttpService(
            userAgent: _userAgent,
            httpClient: MockClient((request) async {
              sent.add(request);
              return http.Response(_declinedLanguageFeed, 200);
            }),
          ),
          kindsOf: _epubKinds,
          onCapabilitiesRefreshed: (_, caps) => refreshed.add(caps),
        );

        await source.fetch(
          Uri.parse(_catalog),
          caps: const CatalogCapabilities(
            sourceDialect: 'standard',
            kinds: {'audiobook'},
            kindsAreRecorded: true,
            languageCodes: ['en'],
          ),
        );

        expect(refreshed, isEmpty);
      },
    );
  });

  group('the dialect comes from the record, never from the address', () {
    test('the record names it', () async {
      const registered = {
        'standard': StandardEntryDialect(),
        'second': SecondEntryDialect(),
      };
      final second =
          await sourceAnswering(
            _dialectSensitiveFeed,
            dialects: registered,
          ).fetch(
            Uri.parse(_catalog),
            caps: const CatalogCapabilities(sourceDialect: 'second'),
          );
      final standard =
          await sourceAnswering(
            _dialectSensitiveFeed,
            dialects: registered,
          ).fetch(
            Uri.parse(_catalog),
            caps: const CatalogCapabilities(sourceDialect: 'standard'),
          );

      expect(second.entries.first.title, 'MAJOOR FRANS (DUTCH)');
      expect(second.entries.first.author, 'Jane Austen');
      expect(standard.entries.first.title, 'Majoor Frans (Dutch)');
      expect(standard.entries.first.author, isNull);
    });

    test('a record naming nobody still reads the feed', () async {
      final feed = await sourceAnswering(
        _dialectSensitiveFeed,
      ).fetch(Uri.parse(_catalog), caps: CatalogCapabilities.stranger);

      expect(feed.entries, hasLength(1));
    });

    test(
      'a record naming a dialect nobody registered still reads it',
      () async {
        final feed = await sourceAnswering(_dialectSensitiveFeed).fetch(
          Uri.parse(_catalog),
          caps: const CatalogCapabilities(sourceDialect: 'nobody'),
        );

        expect(feed.entries, hasLength(1));
      },
    );

    test('a record that is wrong is re-derived, not obeyed', () async {
      final feed =
          await sourceAnswering(
            _dialectSensitiveFeed,
            dialects: const {
              'standard': UnreadableDialect(),
              'second': SecondEntryDialect(),
            },
          ).fetch(
            Uri.parse(_catalog),
            caps: const CatalogCapabilities(sourceDialect: 'standard'),
          );

      expect(feed.entries.first.title, 'MAJOOR FRANS (DUTCH)');
    });
  });

  group('the feed cache', () {
    test('a second ask inside the window costs no request', () async {
      final source = sourceAnswering(_dialectSensitiveFeed);

      await source.fetch(Uri.parse(_catalog));
      await source.fetch(Uri.parse(_catalog));

      expect(sent, hasLength(1));
    });

    test('an ask after the window costs one', () async {
      final source = sourceAnswering(
        _dialectSensitiveFeed,
        cacheTtl: Duration.zero,
      );

      await source.fetch(Uri.parse(_catalog));
      await source.fetch(Uri.parse(_catalog));

      expect(sent, hasLength(2));
    });

    test('keeps 32 feeds and evicts the oldest', () async {
      final source = sourceAnswering(_dialectSensitiveFeed);

      for (var i = 0; i < 33; i++) {
        await source.fetch(Uri.parse('$_catalog?page=$i'));
      }
      // The oldest write is gone, so asking for it again costs a request;
      // the newest is still answered from memory.
      await source.fetch(Uri.parse('$_catalog?page=0'));
      await source.fetch(Uri.parse('$_catalog?page=32'));

      expect(sent, hasLength(34));
    });

    test('a second ask for an address already in flight joins it', () async {
      final release = Completer<void>();
      final source = OpdsCatalogSource(
        http: HttpService(
          userAgent: _userAgent,
          httpClient: MockClient((request) async {
            sent.add(request);
            await release.future;
            return http.Response(_dialectSensitiveFeed, 200);
          }),
        ),
      );

      final first = source.fetch(Uri.parse(_catalog));
      final second = source.fetch(Uri.parse(_catalog));
      release.complete();
      final feeds = await Future.wait([first, second]);

      expect(sent, hasLength(1));
      expect(identical(feeds.first, feeds.last), isTrue);
    });
  });

  group('search', () {
    const template = 'https://source.test/s?q={searchTerms}';

    test('sends the terms where the record says, percent-encoded', () async {
      await sourceAnswering(_dialectSensitiveFeed).search(
        'jane austen',
        caps: const CatalogCapabilities(searchTemplate: template),
      );

      expect(sent.single.url.toString(), 'https://source.test/s?q=jane+austen');
    });

    test('hands back the entries the catalog sent, unfolded', () async {
      const body = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:results</id>
  <title>Search</title>
  <entry><id>a</id><title>Pride and Prejudice</title>
    <author><name>Jane Austen</name></author></entry>
  <entry><id>b</id><title>Pride and Prejudice</title>
    <author><name>Jane Austen</name></author></entry>
  <entry><id>c</id><title>Moby Dick</title>
    <author><name>Herman Melville</name></author></entry>
</feed>''';

      final feed = await sourceAnswering(body).search(
        'austen',
        caps: const CatalogCapabilities(searchTemplate: template),
      );

      expect(feed.entries.map((entry) => entry.id), ['a', 'b', 'c']);
      expect(feed.entries.expand((entry) => entry.mergedMembers), isEmpty);
      expect(feed.title, 'Search');
    });

    test('asking a catalog that publishes none is a call-site error', () async {
      await expectLater(
        sourceAnswering(
          _dialectSensitiveFeed,
        ).search('austen', caps: CatalogCapabilities.stranger),
        throwsArgumentError,
      );
      expect(sent, isEmpty);
    });
  });

  group('the feed the catalog sent is the feed the caller gets', () {
    test('nothing is dropped on the way out', () async {
      final feed = await sourceAnswering(
        _feedWithEntries(5),
      ).fetch(Uri.parse(_catalog));

      expect(feed.entries.map((e) => e.title), [
        'Entry 0',
        'Entry 1',
        'Entry 2',
        'Entry 3',
        'Entry 4',
      ]);
    });
  });
}
