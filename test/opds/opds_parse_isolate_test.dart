import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:carina/catalog.dart';
import 'package:carina/opds.dart';

String fixture(String name) =>
    File('test/fixtures/opds/handwritten/$name').readAsStringSync();

/// Every field of [feed] as plain values, so two parses can be compared.
///
/// `CatalogFeed`, `CatalogEntry` and `CatalogLink` override neither `operator ==` nor
/// `hashCode`, so `expect(feed, equals(other))` falls back to identity and can
/// never hold for two separate parses — hop or no hop. `DateTime` and
/// `CatalogLinkRel` do compare by value, so they go in as they are.
List<Object?> feedShape(CatalogFeed feed) => [
  feed.id,
  feed.title,
  feed.author,
  feed.subtitle,
  feed.icon,
  feed.updated,
  linkShapes(feed.links),
  for (final entry in feed.entries)
    [
      entry.id,
      entry.title,
      entry.author,
      entry.summary,
      entry.updated,
      entry.subjects,
      entry.language,
      linkShapes(entry.links),
    ],
];

List<Object?> linkShapes(List<CatalogLink> links) => [
  for (final link in links) [link.href, link.type, link.rel, link.title],
];

void main() {
  group('parseOpdsFeed - direct call', () {
    test('reads a body with the standard dialect', () {
      const url = 'http://example.com/catalog';
      final body = fixture('standard_feed.xml');

      expect(
        feedShape(
          parseOpdsFeed(
            OpdsFeedParseRequest(
              body: body,
              url: url,
              dialect: const StandardEntryDialect(),
            ),
          ),
        ),
        feedShape(
          OpdsFeedParser(
            dialect: const StandardEntryDialect(),
          ).parse(body, url),
        ),
      );
    });

    test('reads the same body differently under the Gutenberg dialect', () {
      // The Gutenberg dialect reads the author out of `<content>` and strips
      // the title's language suffix, the standard dialect does neither, so the
      // two answers differ and neither expectation below is vacuous.
      const url = 'https://www.gutenberg.org/ebooks/22946.opds';
      const body = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Catalog</title>
  <entry>
    <id>urn:gutenberg:22946:0</id>
    <title>Majoor Frans (Dutch)</title>
    <content type="text">Jane Austen</content>
  </entry>
</feed>''';

      final asGutenberg = feedShape(
        parseOpdsFeed(
          OpdsFeedParseRequest(
            body: body,
            url: url,
            dialect: const GutenbergEntryDialect(),
          ),
        ),
      );
      final asStandard = feedShape(
        parseOpdsFeed(
          OpdsFeedParseRequest(
            body: body,
            url: url,
            dialect: const StandardEntryDialect(),
          ),
        ),
      );

      expect(
        asGutenberg,
        feedShape(
          OpdsFeedParser(
            dialect: const GutenbergEntryDialect(),
          ).parse(body, url),
        ),
      );
      expect(
        asStandard,
        feedShape(
          OpdsFeedParser(
            dialect: const StandardEntryDialect(),
          ).parse(body, url),
        ),
      );
      // The dialect, not the address, is what decides.
      expect(asGutenberg, isNot(asStandard));
    });

    test('throws on a malformed body', () {
      expect(
        () => parseOpdsFeed(
          OpdsFeedParseRequest(
            body: fixture('invalid_feeds.xml'),
            url: 'http://example.com/invalid',
            dialect: const StandardEntryDialect(),
          ),
        ),
        throwsA(anything),
      );
    });
  });

  group('parseOpdsFeed - through a real compute hop', () {
    test('the whole feed graph survives the crossing', () async {
      const url = 'https://www.gutenberg.org/ebooks/search.opds/';
      final body = fixture('gutenberg_feed.xml');

      final crossed = await compute(
        parseOpdsFeed,
        OpdsFeedParseRequest(
          body: body,
          url: url,
          dialect: const GutenbergEntryDialect(),
        ),
      );

      expect(
        feedShape(crossed),
        feedShape(
          OpdsFeedParser(
            dialect: const GutenbergEntryDialect(),
          ).parse(body, url),
        ),
      );
      // Enum identity is the risk worth naming: isNavigationEntry, coverUrl,
      // acquisitionLinks and nextLink are all `rel ==` tests, so a rel that
      // came back as a foreign instance would make every catalog signal go
      // silently false instead of throwing.
      expect(crossed.entries.first.links.first.rel, CatalogLinkRel.acquisition);
      expect(crossed.entries.first.coverUrl, isNotNull);
      expect(crossed.entries.first.acquisitionLinks, isNotEmpty);
    });

    test('a Sound entry crosses with its date and no invented link', () async {
      const url = 'https://www.gutenberg.org/ebooks/22946.opds';
      final body = fixture('gutenberg_22946_sound.opds');

      final crossed = await compute(
        parseOpdsFeed,
        OpdsFeedParseRequest(
          body: body,
          url: url,
          dialect: const GutenbergEntryDialect(),
        ),
      );
      final entry = crossed.entries.first;

      expect(entry.acquisitionLinks, isEmpty);
      expect(
        entry.updated,
        OpdsFeedParser(
          dialect: const GutenbergEntryDialect(),
        ).parse(body, url).entries.first.updated,
      );
    });

    test('a malformed body completes with an error, not a feed', () async {
      await expectLater(
        compute(
          parseOpdsFeed,
          OpdsFeedParseRequest(
            body: fixture('invalid_feeds.xml'),
            url: 'http://example.com/invalid',
            dialect: const StandardEntryDialect(),
          ),
        ),
        throwsA(anything),
      );
    });
  });
}
