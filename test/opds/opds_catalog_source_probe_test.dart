// Ported from fablum's
// test/features/opds/services/opds_search_service_lookup_test.dart.
//
// The donor keyed its cases on `OpdsRepository.defaultFeeds.single.url` — a
// built-in catalog address, which carina ships none of. Every case here passes
// the root address to `probe` explicitly. Its capability-write assertions
// become assertions on the record `probe` hands back: carina's source stores
// nothing, so there is no repository, no `sqflite` and no mockito here at all.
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
const _root = 'https://source.test/opds/';
const _description = 'https://source.test/opds/search.xml';

String _rootFeed({String? searchHref}) =>
    '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom"
      xmlns:dcterms="http://purl.org/dc/terms/">
  <id>$_root</id>
  <title>A source</title>
${searchHref == null ? '' : '  <link rel="search" href="$searchHref" type="application/atom+xml"/>'}
  <entry>
    <id>$_root novels</id>
    <title>Novels</title>
    <link rel="subsection" href="${_root}novels"
          type="application/atom+xml;profile=opds-catalog;kind=acquisition"/>
  </entry>
  <entry>
    <id>$_root one</id>
    <title>One</title>
    <dcterms:language>nl</dcterms:language>
    <link rel="http://opds-spec.org/acquisition" href="${_root}one.epub"
          type="application/epub+zip"/>
  </entry>
</feed>''';

void main() {
  setUpAll(CarinaLogger.enableTestMode);

  late List<String> asked;

  /// A source answering each address in [bodies]; anything else is a 404.
  ///
  /// [onCapabilitiesRefreshed] is the app's write path: what reaches it is
  /// what the app would store.
  OpdsCatalogSource sourceAnswering(
    Map<String, (String, int)> bodies, {
    void Function(Uri address, CatalogCapabilities refreshed)?
    onCapabilitiesRefreshed,
  }) => OpdsCatalogSource(
    http: HttpService(
      userAgent: _userAgent,
      httpClient: MockClient((request) async {
        final url = request.url.toString();
        asked.add(url);
        final answer = bodies[url];
        return answer == null
            ? http.Response('not found', 404)
            : http.Response(answer.$1, answer.$2);
      }),
    ),
    onCapabilitiesRefreshed: onCapabilitiesRefreshed,
  );

  setUp(() => asked = []);

  group('the record probe builds', () {
    test('names the dialect that read the root', () async {
      final record = await sourceAnswering({
        _root: (_rootFeed(), 200),
      }).probe(Uri.parse(_root));

      expect(record.sourceDialect, 'standard');
    });

    test('a body only one dialect can read names that one', () async {
      // The standard reading cannot read this body at all, so the second one
      // is the only reading left. The record is re-derived from what actually
      // parsed, never sniffed from the address.
      const body =
          '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>$_root</id>
  <title>A source</title>
  <entry><id>a</id><title>Majoor Frans (Dutch)</title></entry>
</feed>''';
      final source = OpdsCatalogSource(
        http: HttpService(
          userAgent: _userAgent,
          httpClient: MockClient((request) async {
            asked.add(request.url.toString());
            return http.Response(body, 200);
          }),
        ),
        dialects: const {
          'standard': UnreadableDialect(),
          'second': SecondEntryDialect(),
        },
      );

      expect((await source.probe(Uri.parse(_root))).sourceDialect, 'second');
    });

    test('widens the language codes the root showed', () async {
      final record = await sourceAnswering({
        _root: (_rootFeed(), 200),
      }).probe(Uri.parse(_root));

      expect(record.languageCodes, ['nl']);
    });

    test('names the way in whose own link offers items', () async {
      final record = await sourceAnswering({
        _root: (_rootFeed(), 200),
      }).probe(Uri.parse(_root));

      expect(record.primaryWayIn, '${_root}novels');
    });

    test('says nothing about kinds: those are the app\'s', () async {
      final record = await sourceAnswering({
        _root: (_rootFeed(), 200),
      }).probe(Uri.parse(_root));

      expect(record.kinds, isEmpty);
      expect(record.kindsAreRecorded, isFalse);
    });

    test('a root that will not answer is the ending it gave', () async {
      await expectLater(
        sourceAnswering(const {}).probe(Uri.parse(_root)),
        throwsA(isA<CatalogGoneError>()),
      );
    });
  });

  group('the search service', () {
    test('an inline template needs no description at all', () async {
      final record = await sourceAnswering({
        _root: (_rootFeed(searchHref: '${_root}s?q={searchTerms}'), 200),
      }).probe(Uri.parse(_root));

      expect(
        record.searchTemplate,
        'https://source.test/opds/s?q={searchTerms}',
      );
      expect(record.searchExamples, isEmpty);
      expect(asked, [_root]);
    });

    test('a described service is fetched once and adopted', () async {
      final record = await sourceAnswering({
        _root: (_rootFeed(searchHref: _description), 200),
        _description: (
          '''
<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
  <Url type="application/atom+xml"
       template="http://source.test/search?q={searchTerms}"/>
  <Query role="example" searchTerms="jules verne"/>
</OpenSearchDescription>''',
          200,
        ),
      }).probe(Uri.parse(_root));

      expect(
        record.searchTemplate,
        'https://source.test/search?q={searchTerms}',
      );
      expect(record.searchExamples, ['jules verne']);
      expect(asked, [_root, _description]);
    });

    test('the recorded description is read the same way', () async {
      const catalog = 'https://www.gutenberg.org/ebooks.opds/';
      const osd = 'https://www.gutenberg.org/catalog/osd-books.xml';
      final record = await sourceAnswering({
        catalog: (recordedText(catalog), 200),
        osd: (recordedText(osd), 200),
      }).probe(Uri.parse(catalog));

      expect(
        record.searchTemplate,
        'https://www.gutenberg.org/ebooks/search.opds/?query={searchTerms}',
      );
      expect(record.searchExamples, [
        'shakespeare hamlet',
        'doyle detective',
        'love stories',
      ]);
    });

    test('a description naming a stranger\'s host is refused whole', () async {
      final record = await sourceAnswering({
        _root: (_rootFeed(searchHref: _description), 200),
        _description: (
          '''
<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
  <Url type="application/atom+xml"
       template="https://elsewhere.example/search?q={searchTerms}"/>
</OpenSearchDescription>''',
          200,
        ),
      }).probe(Uri.parse(_root));

      expect(record.searchTemplate, isNull);
    });

    test('a refused description answers the record, never an error', () async {
      final record = await sourceAnswering({
        _root: (_rootFeed(searchHref: _description), 200),
        _description: ('Forbidden', 403),
      }).probe(Uri.parse(_root));

      expect(record.searchTemplate, isNull);
      expect(record.sourceDialect, 'standard');
    });

    test(
      'a catalog that advertises none has none, and costs nothing',
      () async {
        final record = await sourceAnswering({
          _root: (readFixtureString('handwritten/searchless_catalog.xml'), 200),
        }).probe(Uri.parse(_root));

        expect(record.searchTemplate, isNull);
        expect(asked, [_root]);
      },
    );
  });

  group('what a probe hands the app to record', () {
    late List<(Uri, CatalogCapabilities)> recorded;

    setUp(() => recorded = []);

    OpdsCatalogSource recording(Map<String, (String, int)> bodies) =>
        sourceAnswering(
          bodies,
          onCapabilitiesRefreshed: (address, caps) =>
              recorded.add((address, caps)),
        );

    test('a description that would not come is not written down', () async {
      // The whole of CAT-6. A refusal recorded as "no search" is a catalog
      // whose search box never comes back, so nothing is recorded at all and
      // the next open asks again — which is what main did.
      final source = recording({
        _root: (_rootFeed(searchHref: _description), 200),
        _description: ('Forbidden', 403),
      });

      final record = await source.probe(Uri.parse(_root));

      expect(recorded, isEmpty);
      expect(record.searchTemplate, isNull);

      asked = [];
      await source.probe(Uri.parse(_root));

      // The description is asked again, which is the open question. The root
      // is not: the probe reads the parse the first one paid for, from the
      // same cache a fetch reads (`CAT-11`), and main's own root cache did
      // the same within its five minutes.
      expect(asked, [_description]);
      expect(recorded, isEmpty);
    });

    test('a description naming a stranger is not written down', () async {
      final record = await recording({
        _root: (_rootFeed(searchHref: _description), 200),
        _description: (
          '''
<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
  <Url type="application/atom+xml"
       template="https://elsewhere.example/search?q={searchTerms}"/>
</OpenSearchDescription>''',
          200,
        ),
      }).probe(Uri.parse(_root));

      expect(recorded, isEmpty);
      expect(record.searchTemplate, isNull);
    });

    test('a catalog that advertises none records that it has none', () async {
      final record = await recording({
        _root: (readFixtureString('handwritten/searchless_catalog.xml'), 200),
      }).probe(Uri.parse(_root));

      expect(recorded, hasLength(1));
      expect(recorded.single.$1, Uri.parse(_root));
      expect(recorded.single.$2.searchTemplate, isNull);
      expect(record.searchTemplate, isNull);
    });

    test('a service that answered is written down with it', () async {
      await recording({
        _root: (_rootFeed(searchHref: _description), 200),
        _description: (
          '''
<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
  <Url type="application/atom+xml"
       template="http://source.test/search?q={searchTerms}"/>
  <Query role="example" searchTerms="jules verne"/>
</OpenSearchDescription>''',
          200,
        ),
      }).probe(Uri.parse(_root));

      expect(recorded, hasLength(1));
      expect(
        recorded.single.$2.searchTemplate,
        'https://source.test/search?q={searchTerms}',
      );
      expect(recorded.single.$2.searchExamples, ['jules verne']);
    });

    test('a probe given a record widens it rather than replacing it', () async {
      // `A2-CAT-6`. An app re-asking the search question hands its record
      // over, so what comes back is that record plus the template. A probe
      // that started from `CatalogCapabilities.stranger` would answer with
      // the way in, the language token and the recorded timeout all gone,
      // and the app stores whatever it is handed.
      const stored = CatalogCapabilities(
        sourceDialect: 'standard',
        languageQueryToken: 'l.',
        languageCodes: ['nl'],
        primaryWayIn: '${_root}novels',
        requestTimeout: Duration(seconds: 20),
      );

      final record = await recording({
        _root: (_rootFeed(searchHref: _description), 200),
        _description: (
          '''
<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
  <Url type="application/atom+xml"
       template="http://source.test/search?q={searchTerms}"/>
</OpenSearchDescription>''',
          200,
        ),
      }).probe(Uri.parse(_root), caps: stored);

      expect(
        record.searchTemplate,
        'https://source.test/search?q={searchTerms}',
      );
      expect(record.languageQueryToken, 'l.');
      expect(record.primaryWayIn, '${_root}novels');
      expect(record.requestTimeout, const Duration(seconds: 20));
      // One write, carrying the stored way in: the root this probe read adds
      // nothing to the record, so the only thing published is the answer.
      expect(recorded.single.$2.primaryWayIn, '${_root}novels');
    });
  });
}
