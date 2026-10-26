import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:carina/catalog.dart';
import 'package:carina/opds.dart';

import 'opds_fixture_catalog.dart';

/// The rules that hold whatever dialect the catalog's record names. Every
/// group here runs under both shipped dialects — a rule that reads
/// differently under one of them belongs in the Gutenberg suite instead.
void main() {
  for (final MapEntry(key: name, value: dialect)
      in OpdsCatalogSource.defaultDialects.entries) {
    final parser = OpdsFeedParser(dialect: dialect);

    group('OpdsFeedParser ($name)', () {
      group('basic parsing', () {
        test('parses minimal valid feed', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test-feed</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.id, 'urn:uuid:test-feed');
          expect(feed.title, 'Test Feed');
          expect(feed.author, isNull);
          expect(feed.subtitle, isNull);
          expect(feed.updated, DateTime.parse('2024-01-15T12:00:00Z'));
          expect(feed.entries, isEmpty);
        });

        test('uses baseUrl as id fallback when id missing', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.id, 'https://example.com/feed');
        });

        test('defaults to "Untitled" when title missing', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <updated>2024-01-15T12:00:00Z</updated>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.title, 'Untitled');
        });

        test('parses feed with author', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <author>
    <name>Test Publisher</name>
  </author>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.author, 'Test Publisher');
        });

        test('parses feed with subtitle', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <subtitle>A collection of books</subtitle>
  <updated>2024-01-15T12:00:00Z</updated>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.subtitle, 'A collection of books');
        });
      });

      group('entry parsing', () {
        test('parses entry with all fields', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <author>
      <name>Test Author</name>
    </author>
    <summary>A test book summary</summary>
    <updated>2024-01-15T10:00:00Z</updated>
    <category label="Fiction" term="fiction"/>
    <link rel="http://opds-spec.org/acquisition" href="http://example.com/book.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.entries, hasLength(1));
          final entry = feed.entries.first;
          expect(entry.id, 'urn:uuid:book-001');
          expect(entry.title, 'Test Book');
          expect(entry.author, 'Test Author');
          expect(entry.summary, 'A test book summary');
          expect(entry.updated, DateTime.parse('2024-01-15T10:00:00Z'));
          expect(entry.subjectLabels, ['Fiction']);
          expect(entry.links, hasLength(1));
        });

        test('defaults to "Untitled" for entry without title', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.entries.first.title, 'Untitled');
        });

        test('parses multiple entries', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Book 1</title>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
  <entry>
    <id>urn:uuid:book-002</id>
    <title>Book 2</title>
    <updated>2024-01-15T11:00:00Z</updated>
  </entry>
  <entry>
    <id>urn:uuid:book-003</id>
    <title>Book 3</title>
    <updated>2024-01-15T12:00:00Z</updated>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.entries, hasLength(3));
          expect(feed.entries[0].title, 'Book 1');
          expect(feed.entries[1].title, 'Book 2');
          expect(feed.entries[2].title, 'Book 3');
        });
      });

      group('link parsing', () {
        test('parses acquisition link', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="http://example.com/book.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');
          final link = feed.entries.first.links.first;

          expect(link.href, 'http://example.com/book.epub');
          expect(link.type, 'application/epub+zip');
          expect(link.rel, CatalogLinkRel.acquisition);
        });

        test('parses multiple acquisition link types', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition/open-access" href="http://example.com/free.epub" type="application/epub+zip"/>
    <link rel="http://opds-spec.org/acquisition/buy" href="http://example.com/buy" type="text/html"/>
    <link rel="http://opds-spec.org/acquisition/sample" href="http://example.com/sample.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');
          final links = feed.entries.first.links;

          expect(links, hasLength(3));
          expect(links[0].rel, CatalogLinkRel.acquisitionOpenAccess);
          expect(links[1].rel, CatalogLinkRel.acquisitionBuy);
          expect(links[2].rel, CatalogLinkRel.acquisitionSample);
        });

        test('parses image and thumbnail links', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/image" href="http://example.com/cover.jpg" type="image/jpeg"/>
    <link rel="http://opds-spec.org/image/thumbnail" href="http://example.com/thumb.jpg" type="image/jpeg"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');
          final links = feed.entries.first.links;

          expect(links, hasLength(2));
          expect(links[0].rel, CatalogLinkRel.image);
          expect(links[1].rel, CatalogLinkRel.thumbnail);
        });

        test('parses navigation links (subsection, search, start, next)', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <link rel="subsection" href="http://example.com/section" type="application/atom+xml"/>
  <link rel="search" href="http://example.com/search" type="application/opensearchdescription+xml"/>
  <link rel="start" href="http://example.com/start" type="application/atom+xml"/>
  <link rel="next" href="http://example.com/next" type="application/atom+xml"/>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');
          final links = feed.links;

          expect(links, hasLength(4));
          expect(links[0].rel, CatalogLinkRel.subsection);
          expect(links[1].rel, CatalogLinkRel.search);
          expect(links[2].rel, CatalogLinkRel.start);
          expect(links[3].rel, CatalogLinkRel.next);
        });

        test('parses link with optional title attribute', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="http://example.com/book.epub" type="application/epub+zip" title="EPUB (no images)"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');
          final link = feed.entries.first.links.first;

          expect(link.title, 'EPUB (no images)');
        });

        test('defaults to CatalogLinkRel.other for unknown rel', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <link rel="unknown-relation" href="http://example.com/unknown" type="text/html"/>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');
          final link = feed.links.first;

          expect(link.rel, CatalogLinkRel.other);
        });

        test('parses rel="alternate", the book\'s own web page', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <link rel="alternate" href="/ebooks/1342" type="text/html" title="HTML Page"/>
</feed>''';

          final link = parser
              .parse(xml, 'https://example.com/feed')
              .links
              .first;

          expect(link.rel, CatalogLinkRel.alternate);
          expect(link.href, 'https://example.com/ebooks/1342');
        });

        test('parses the navigation rels in every spelling catalogs send', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <link rel="http://opds-spec.org/subsection" href="http://example.com/a" type="application/atom+xml"/>
  <link rel="subsection" href="http://example.com/b" type="application/atom+xml"/>
  <link rel="collection" href="http://example.com/c" type="application/atom+xml"/>
  <link rel="related" href="http://example.com/d" type="application/atom+xml"/>
</feed>''';

          final links = parser.parse(xml, 'https://example.com/feed').links;

          expect(links[0].rel, CatalogLinkRel.subsection);
          expect(links[1].rel, CatalogLinkRel.subsection);
          expect(links[2].rel, CatalogLinkRel.collection);
          expect(links[3].rel, CatalogLinkRel.related);
        });

        test('acquisition rels still win over the navigation tests', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <link rel="http://opds-spec.org/acquisition/open-access" href="http://example.com/free.epub" type="application/epub+zip"/>
</feed>''';

          final links = parser.parse(xml, 'https://example.com/feed').links;

          expect(links.single.rel, CatalogLinkRel.acquisitionOpenAccess);
        });
      });

      group('relative url resolution', () {
        test('resolves relative URLs against baseUrl', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="book.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/opds/feed');
          final link = feed.entries.first.links.first;

          expect(link.href, 'https://example.com/opds/book.epub');
        });

        test('resolves root-relative URLs', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="/downloads/book.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/opds/feed');
          final link = feed.entries.first.links.first;

          expect(link.href, 'https://example.com/downloads/book.epub');
        });

        test('keeps absolute URLs unchanged', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="https://cdn.example.com/book.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/opds/feed');
          final link = feed.entries.first.links.first;

          expect(link.href, 'https://cdn.example.com/book.epub');
        });

        test('resolves parent directory references', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="../downloads/book.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/opds/feed');
          final link = feed.entries.first.links.first;

          expect(link.href, 'https://example.com/downloads/book.epub');
        });
      });

      group('addresses this app cannot open', () {
        test('drops every link whose href resolves to nothing openable', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="related" type="application/atom+xml"/>
    <link rel="related" href="" type="application/atom+xml"/>
    <link rel="related" href="   " type="application/atom+xml"/>
    <link rel="related" href="httpfoo:/x" type="application/atom+xml"/>
    <link rel="related" href="mailto:a@b.c" type="application/atom+xml"/>
    <link rel="related" href="/ebooks/author/68.opds" title="By Austen, Jane…" type="application/atom+xml"/>
  </entry>
</feed>''';

          final feed = parser.parse(
            xml,
            'https://www.gutenberg.org/ebooks/1342.opds',
          );
          final links = feed.entries.single.links;

          expect(links, hasLength(1));
          expect(
            links.single.href,
            'https://www.gutenberg.org/ebooks/author/68.opds',
          );
          expect(links.single.title, 'By Austen, Jane…');
        });

        test('keeps an absolute address whatever case its scheme carries', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <link rel="start" href="HTTPS://cdn.example.com/start.opds" type="application/atom+xml"/>
</feed>''';

          final links = parser.parse(xml, 'https://example.com/feed').links;

          expect(links.single.href, 'HTTPS://cdn.example.com/start.opds');
        });
      });

      group('categories', () {
        test('parses categories with label attribute', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <category label="Science Fiction"/>
    <category label="Adventure"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');
          final subjects = feed.entries.first.subjectLabels;

          expect(subjects, hasLength(2));
          expect(subjects, contains('Science Fiction'));
          expect(subjects, contains('Adventure'));
        });

        test('falls back to term attribute when label missing', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <category term="fiction"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');
          final subjects = feed.entries.first.subjectLabels;

          expect(subjects, hasLength(1));
          expect(subjects.first, 'fiction');
        });

        test('ignores empty categories', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <category label=""/>
    <category term=""/>
    <category/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');
          final subjects = feed.entries.first.subjects;

          expect(subjects, isEmpty);
        });
      });

      group('date handling', () {
        test('parses ISO 8601 dates', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:30:45Z</updated>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.updated, DateTime.parse('2024-01-15T12:30:45Z'));
        });

        test('returns null for invalid date format', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>invalid-date</updated>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.updated, isNull);
        });

        test('returns null for missing date', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.updated, isNull);
        });
      });

      group('text handling', () {
        test('trims whitespace from text fields', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>  Test Feed  </title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>  Book Title  </title>
    <summary>  Summary text  </summary>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.title, 'Test Feed');
          expect(feed.entries.first.title, 'Book Title');
          expect(feed.entries.first.summary, 'Summary text');
        });

        test('handles CDATA sections in text', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title><![CDATA[Test Feed with <special> characters]]></title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title><![CDATA[Book with <title>]]></title>
    <summary><![CDATA[Summary with <b>HTML</b> tags]]></summary>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.title, 'Test Feed with <special> characters');
          expect(feed.entries.first.title, 'Book with <title>');
          expect(feed.entries.first.summary, 'Summary with <b>HTML</b> tags');
        });

        test('handles HTML entities', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test &amp; Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Book &lt;Title&gt;</title>
    <summary>Summary &quot;text&quot; with &apos;quotes&apos;</summary>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.title, 'Test & Feed');
          expect(feed.entries.first.title, 'Book <Title>');
          expect(feed.entries.first.summary, 'Summary "text" with \'quotes\'');
        });
      });

      group('large feeds', () {
        test('parses feed with 100 entries', () {
          final entries = List.generate(
            100,
            (i) =>
                '''
  <entry>
    <id>urn:uuid:book-${i.toString().padLeft(3, '0')}</id>
    <title>Book ${i + 1}</title>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>''',
          ).join('\n');

          final xml =
              '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Large Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
$entries
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.entries, hasLength(100));
          expect(feed.entries[0].title, 'Book 1');
          expect(feed.entries[99].title, 'Book 100');
        });

        test('handles entry with many links', () {
          final links = List.generate(
            20,
            (i) =>
                '<link rel="http://opds-spec.org/acquisition" href="http://example.com/link$i.epub" type="application/epub+zip"/>',
          ).join('\n    ');

          final xml =
              '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Book with many links</title>
    <updated>2024-01-15T10:00:00Z</updated>
    $links
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.entries.first.links, hasLength(20));
        });
      });

      group('namespace handling', () {
        test('parses feed with multiple namespaces', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom"
      xmlns:dcterms="http://purl.org/dc/terms/"
      xmlns:opds="http://opds-spec.org/2010/catalog">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.title, 'Test Feed');
          expect(feed.entries, hasLength(1));
        });

        test('parses feed without explicit namespace', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed>
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
</feed>''';

          final feed = parser.parse(xml, 'https://example.com/feed');

          expect(feed.title, 'Test Feed');
        });
      });
      group('link parsing - Gutenberg-shaped feeds', () {
        test('parses EPUB acquisition links', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/123.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/feed');
          final link = feed.entries.first.links.first;

          expect(link.href, 'http://gutenberg.org/ebooks/123.epub');
          expect(link.type, 'application/epub+zip');
          expect(link.rel, CatalogLinkRel.acquisition);
        });

        test('parses EPUB3 links with version MIME type', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/123.epub" type="application/epub+zip;version=3"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/feed');
          final link = feed.entries.first.links.first;

          expect(link.type, 'application/epub+zip;version=3');
        });

        test('parses "no images" EPUB variant with title attribute', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/123-noimages.epub" type="application/epub+zip" title="EPUB (no images)"/>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/123.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/feed');
          final links = feed.entries.first.links;

          expect(links, hasLength(2));
          expect(links[0].title, 'EPUB (no images)');
          expect(links[1].title, isNull);
        });

        test('handles multiple EPUB formats (EPUB3, standard, no-images)', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/123.epub3" type="application/epub+zip;version=3"/>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/123.epub" type="application/epub+zip"/>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/123-noimages.epub" type="application/epub+zip" title="EPUB (no images)"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/feed');
          final links = feed.entries.first.links;

          expect(links, hasLength(3));
          expect(links[0].type, 'application/epub+zip;version=3');
          expect(links[1].type, 'application/epub+zip');
          expect(links[2].title, 'EPUB (no images)');
        });

        test('parses PDF acquisition links', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/123.pdf" type="application/pdf"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/feed');
          final link = feed.entries.first.links.first;

          expect(link.type, 'application/pdf');
        });

        test('parses cover image links', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/image" href="http://gutenberg.org/cache/epub/123/pg123.cover.medium.jpg" type="image/jpeg"/>
    <link rel="http://opds-spec.org/image/thumbnail" href="http://gutenberg.org/cache/epub/123/pg123.cover.small.jpg" type="image/jpeg"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/feed');
          final links = feed.entries.first.links;

          expect(links, hasLength(2));
          expect(links[0].rel, CatalogLinkRel.image);
          expect(links[1].rel, CatalogLinkRel.thumbnail);
        });

        test('handles base64 data URI thumbnails (Gutenberg quirk)', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/image/thumbnail" href="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==" type="image/png"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/feed');
          final link = feed.entries.first.links.first;

          expect(link.rel, CatalogLinkRel.thumbnail);
          expect(link.href, startsWith('data:image/png;base64,'));
        });
      });
      group('navigation entries', () {
        test('parses navigation feed with subsections', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Catalog</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:popular</id>
    <title>Popular Books</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="subsection" href="http://gutenberg.org/ebooks/popular" type="application/atom+xml"/>
  </entry>
  <entry>
    <id>urn:uuid:recent</id>
    <title>Recent Books</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="subsection" href="http://gutenberg.org/ebooks/recent" type="application/atom+xml"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/feed');

          expect(feed.entries, hasLength(2));
          expect(feed.entries[0].title, 'Popular Books');
          expect(feed.entries[0].links.first.rel, CatalogLinkRel.subsection);
          expect(feed.entries[1].title, 'Recent Books');
          expect(feed.entries[1].links.first.rel, CatalogLinkRel.subsection);
        });

        test('handles search links in navigation', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Catalog</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <link rel="search" href="http://gutenberg.org/ebooks/search.opds?query={searchTerms}" type="application/opensearchdescription+xml"/>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/feed');

          expect(feed.links, hasLength(1));
          expect(feed.links.first.rel, CatalogLinkRel.search);
        });
      });
      group('relative url resolution - Gutenberg-shaped feeds', () {
        test('resolves relative URLs against baseUrl', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="ebooks/123.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/catalog/feed');
          final link = feed.entries.first.links.first;

          expect(link.href, 'https://gutenberg.org/catalog/ebooks/123.epub');
        });

        test('keeps absolute URLs unchanged', () {
          const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="http://mirrors.gutenberg.org/ebooks/123.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

          final feed = parser.parse(xml, 'https://gutenberg.org/feed');
          final link = feed.entries.first.links.first;

          expect(link.href, 'http://mirrors.gutenberg.org/ebooks/123.epub');
        });
      });
      group('OpdsFeedParser - Language Extraction', () {
        String feedXmlWithTitle(String title) =>
            '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>$title</title>
    <content type="text">Jane Austen</content>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

        String feedWithLanguageElement(String title, String language) =>
            '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom" xmlns:dcterms="http://purl.org/dc/terms/">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>$title</title>
    <dcterms:language>$language</dcterms:language>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';
        test(
          'resolves language from dcterms:language for suffix-less title',
          () {
            final feed = parser.parse(
              feedWithLanguageElement('Pride and Prejudice', 'en'),
              'https://gutenberg.org/feed',
            );

            expect(feed.entries.first.title, 'Pride and Prejudice');
            expect(feed.entries.first.language, 'en');
          },
        );
        test('leaves language null for a non-language parenthetical', () {
          final feed = parser.parse(
            feedXmlWithTitle('The Art of War (Illustrated)'),
            'https://gutenberg.org/feed',
          );

          expect(feed.entries.first.title, 'The Art of War (Illustrated)');
          expect(feed.entries.first.language, isNull);
        });

        test('leaves language null when no source is present', () {
          final feed = parser.parse(
            feedXmlWithTitle('Pride and Prejudice'),
            'https://gutenberg.org/feed',
          );

          expect(feed.entries.first.language, isNull);
        });

        test('leaves language null for an unknown dcterms code', () {
          final feed = parser.parse(
            feedWithLanguageElement('Some Book', 'xx'),
            'https://gutenberg.org/feed',
          );

          expect(feed.entries.first.language, isNull);
        });
      });

      group('language element in any namespace spelling', () {
        String feedWithRawLanguageElement(String elements) =>
            '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Ein Buch</title>
    $elements
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

        test('reads a dc-prefixed language element', () {
          final feed = parser.parse(
            feedWithRawLanguageElement('<dc:language>de</dc:language>'),
            'https://example.com/feed',
          );

          expect(feed.entries.first.language, 'de');
        });

        test('reads a dcterms-prefixed language element', () {
          final feed = parser.parse(
            feedWithRawLanguageElement(
              '<dcterms:language>de</dcterms:language>',
            ),
            'https://example.com/feed',
          );

          expect(feed.entries.first.language, 'de');
        });

        test('reads a prefix-less language element', () {
          final feed = parser.parse(
            feedWithRawLanguageElement('<language>de</language>'),
            'https://example.com/feed',
          );

          expect(feed.entries.first.language, 'de');
        });

        test('reads a language element bound by a default xmlns', () {
          final feed = parser.parse(
            feedWithRawLanguageElement(
              '<language xmlns="http://purl.org/dc/terms/">de</language>',
            ),
            'https://example.com/feed',
          );

          expect(feed.entries.first.language, 'de');
        });

        test(
          'takes the first code OpdsLanguages knows, not the first element',
          () {
            final feed = parser.parse(
              feedWithRawLanguageElement(
                '<dcterms:language>xx</dcterms:language>'
                '<dc:language>de</dc:language>',
              ),
              'https://example.com/feed',
            );

            expect(feed.entries.first.language, 'de');
          },
        );
      });
      group('feed, links and entries', () {
        group('parse feed', () {
          test('parses basic feed structure', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test-feed</id>
  <title>Test Catalog</title>
  <updated>2024-01-15T12:00:00Z</updated>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');

            expect(feed.id, 'urn:uuid:test-feed');
            expect(feed.title, 'Test Catalog');
            expect(feed.updated, DateTime.utc(2024, 1, 15, 12, 0, 0));
            expect(feed.entries, isEmpty);
          });

          test('parses feed with subtitle', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Main Catalog</title>
  <subtitle>Free ebooks for everyone</subtitle>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');

            expect(feed.subtitle, 'Free ebooks for everyone');
          });

          test('uses baseUrl as id when id is missing', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <title>Test</title>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');

            expect(feed.id, 'https://example.com/opds');
          });

          test('uses Untitled when title is missing', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');

            expect(feed.title, 'Untitled');
          });
        });

        group('parse links', () {
          test('parses navigation links', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <link rel="next" href="/page2" type="application/atom+xml"/>
  <link rel="start" href="/start" type="application/atom+xml"/>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');

            expect(feed.links.length, 2);
            expect(feed.hasNext, true);
            expect(feed.nextLink!.href, 'https://example.com/page2');
          });

          test('resolves relative URLs', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <link rel="next" href="../page2"/>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/catalog/opds');

            expect(feed.nextLink!.href, 'https://example.com/page2');
          });

          test('preserves absolute URLs', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <link rel="next" href="https://other.com/page2"/>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');

            expect(feed.nextLink!.href, 'https://other.com/page2');
          });
        });

        group('parse entries', () {
          test('parses book entry', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>urn:uuid:book-1</id>
    <title>Pride and Prejudice</title>
    <author><name>Jane Austen</name></author>
    <summary>A classic novel about love and society.</summary>
    <updated>2024-01-01T00:00:00Z</updated>
  </entry>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');

            expect(feed.entries.length, 1);
            final entry = feed.entries.first;
            expect(entry.id, 'urn:uuid:book-1');
            expect(entry.title, 'Pride and Prejudice');
            expect(entry.author, 'Jane Austen');
            expect(entry.summary, 'A classic novel about love and society.');
          });

          test('parses entry with acquisition links', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <link rel="http://opds-spec.org/acquisition/open-access" href="/book.epub" type="application/epub+zip"/>
    <link rel="http://opds-spec.org/acquisition" href="/book.pdf" type="application/pdf"/>
  </entry>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');
            final entry = feed.entries.first;

            expect(entry.acquisitionLinks, hasLength(2));
            expect(entry.acquisitionLinks.first.type, 'application/epub+zip');
            expect(
              entry.acquisitionLinks.first.rel,
              CatalogLinkRel.acquisitionOpenAccess,
            );
          });

          test('parses entry with image links', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <link rel="http://opds-spec.org/image" href="/cover.jpg" type="image/jpeg"/>
    <link rel="http://opds-spec.org/image/thumbnail" href="/thumb.jpg" type="image/jpeg"/>
  </entry>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');
            final entry = feed.entries.first;

            expect(entry.coverUrl, isNotNull);
          });

          test('parses navigation entry with subsection', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>fiction</id>
    <title>Fiction</title>
    <link rel="subsection" href="/fiction" type="application/atom+xml"/>
  </entry>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');
            final entry = feed.entries.first;

            expect(entry.isNavigationEntry, true);
            expect(entry.acquisitionLinks, isEmpty);
          });

          test('parses categories', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <category term="fiction" label="Fiction"/>
    <category term="romance" label="Romance"/>
  </entry>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');
            final entry = feed.entries.first;

            expect(entry.subjectLabels, ['Fiction', 'Romance']);
          });

          test('uses term when label is missing', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <category term="fiction"/>
  </entry>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');
            final entry = feed.entries.first;

            expect(entry.subjectLabels, ['fiction']);
          });
        });

        group('parse multiple entries', () {
          test('parses multiple entries in order', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>1</id>
    <title>First Book</title>
  </entry>
  <entry>
    <id>2</id>
    <title>Second Book</title>
  </entry>
  <entry>
    <id>3</id>
    <title>Third Book</title>
  </entry>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');

            expect(feed.entries.length, 3);
            expect(feed.entries[0].title, 'First Book');
            expect(feed.entries[1].title, 'Second Book');
            expect(feed.entries[2].title, 'Third Book');
          });
        });

        group('edge cases', () {
          test('handles entry without author', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Anonymous Work</title>
  </entry>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');
            final entry = feed.entries.first;

            expect(entry.author, isNull);
          });

          test('handles invalid date gracefully', () {
            const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <updated>not-a-date</updated>
</feed>
''';

            final feed = parser.parse(xml, 'https://example.com/opds');

            expect(feed.updated, isNull);
          });
        });
      });
      group('thumbnail links', () {
        test('parses data URI thumbnails', () {
          const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <link type="image/png" rel="http://opds-spec.org/image/thumbnail" href="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="/>
  </entry>
</feed>
''';

          final feed = parser.parse(
            xml,
            'https://www.gutenberg.org/ebooks/search.opds/',
          );
          final entry = feed.entries.first;

          expect(entry.coverUrl, isNotNull);
          expect(entry.coverUrl, startsWith('data:image/png;base64,'));
        });

        test('parses regular URL thumbnails', () {
          const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <link type="image/jpeg" rel="http://opds-spec.org/image" href="https://www.gutenberg.org/cache/epub/1342/pg1342.cover.medium.jpg"/>
  </entry>
</feed>
''';

          final feed = parser.parse(
            xml,
            'https://www.gutenberg.org/ebooks/search.opds/',
          );
          final entry = feed.entries.first;

          expect(
            entry.coverUrl,
            'https://www.gutenberg.org/cache/epub/1342/pg1342.cover.medium.jpg',
          );
        });
      });
    });
  }

  group('the dialect decides which quirks apply', () {
    // One entry that trips every gated rule at once: the author is filed in
    // `<content>`, the title carries a language suffix, and the entry declares
    // itself a DCMIType `Sound`, which neither dialect turns into a link.
    const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Catalog</title>
  <entry>
    <id>urn:gutenberg:22946:0</id>
    <title>Majoor Frans (Dutch)</title>
    <content type="text">Jane Austen</content>
    <category scheme="http://purl.org/dc/terms/DCMIType" term="Sound"/>
  </entry>
</feed>''';

    test('the Gutenberg dialect applies them', () {
      final entry = OpdsFeedParser(
        dialect: const GutenbergEntryDialect(),
      ).parse(xml, 'https://www.gutenberg.org/ebooks/22946.opds').entries.first;

      expect(entry.author, 'Jane Austen');
      expect(entry.summary, isNull);
      expect(entry.title, 'Majoor Frans');
      expect(entry.language, 'nl');
      expect(entry.acquisitionLinks, isEmpty);
    });

    test('the standard dialect applies none of them', () {
      final entry = OpdsFeedParser(
        dialect: const StandardEntryDialect(),
      ).parse(xml, 'https://www.gutenberg.org/ebooks/22946.opds').entries.first;

      expect(entry.author, isNull);
      expect(entry.summary, 'Jane Austen');
      expect(entry.title, 'Majoor Frans (Dutch)');
      expect(entry.language, isNull);
      expect(entry.acquisitionLinks, isEmpty);
    });
  });

  group('the recorded /ebooks/1342.opds', () {
    const url = 'https://www.gutenberg.org/ebooks/1342.opds';
    late CatalogFeed feed;

    setUpAll(() {
      // The recorded body, read straight off disk: the parser takes a string,
      // so this needs no HTTP seam and touches no network.
      final body = File(
        '$opdsFixtureRoot/bodies/09aa40f788db45a1',
      ).readAsStringSync();
      feed = OpdsFeedParser(
        dialect: const GutenbergEntryDialect(),
      ).parse(body, url);
    });

    test('reads the byte length the catalog published on each file', () {
      List<int?> epubLengths(CatalogEntry entry) => [
        for (final link in entry.acquisitionLinks)
          if (link.type?.contains('epub') ?? false) link.length,
      ];
      final first = epubLengths(feed.entries.first);
      final second = epubLengths(feed.entries[1]);

      expect(first, [561102]);
      expect(second, [24836548, 24848783]);
    });

    test('leaves length null where the catalog published none', () {
      final related = feed.entries.first.links.firstWhere(
        (l) => l.rel == CatalogLinkRel.related,
      );

      expect(related.length, isNull);
    });

    test('keeps the summary as the description', () {
      final markup = feed.entries.first.descriptionMarkup;

      expect(markup, isNotNull);
      expect(markup, contains('<p>'));
      expect(markup, contains('(This is an automatically generated summary.)'));
      // The negative is the test: both assertions above hold for the whole
      // unsplit block, which is the behaviour this change replaced.
      expect(markup, isNot(contains('Subject:')));
    });

    test('keeps the apparatus behind it, with hrefs resolved', () {
      // The Wikipedia anchor is in a Note paragraph, which is apparatus. The
      // href is resolved before the split, so it is resolved here too.
      final details = feed.entries.first.descriptionDetailsMarkup;

      expect(details, isNotNull);
      expect(
        details,
        contains('href="https://en.wikipedia.org/wiki/Pride_and_Prejudice"'),
      );
      expect(details, contains('EBook No.: 1342'));
    });

    test('leaves both description fields null for plain text', () {
      final feed = OpdsFeedParser(dialect: const StandardEntryDialect()).parse(
        '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:plain</id>
  <title>Plain</title>
  <entry>
    <id>urn:plain</id>
    <title>Plain book</title>
    <summary type="text">Two paragraphs, no markup.</summary>
  </entry>
</feed>''',
        'https://example.com/feed',
      );

      expect(feed.entries.first.descriptionMarkup, isNull);
      expect(feed.entries.first.descriptionDetailsMarkup, isNull);
      expect(feed.entries.first.summary, 'Two paragraphs, no markup.');
    });

    test('keeps all fourteen related links on each entry', () {
      for (final entry in feed.entries) {
        expect(
          entry.links.where((l) => l.rel == CatalogLinkRel.related),
          hasLength(14),
        );
      }
      expect(
        feed.entries.first.links
            .firstWhere((l) => l.rel == CatalogLinkRel.related)
            .href,
        'https://www.gutenberg.org/ebooks/author/68.opds',
      );
    });
  });
}
