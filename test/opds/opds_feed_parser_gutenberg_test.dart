import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:carina/catalog.dart';
import 'package:carina/opds.dart';

import 'opds_fixture_catalog.dart';

/// The rules only the Gutenberg dialect applies, each with the counterpart
/// that proves [const StandardEntryDialect()] leaves the same feed alone.
void main() {
  final parser = OpdsFeedParser(dialect: const GutenbergEntryDialect());
  final standard = OpdsFeedParser(dialect: const StandardEntryDialect());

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

  group('author from the description', () {
    test('uses standard author element when present', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <author>
      <name>Standard Author</name>
    </author>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');
      expect(feed.entries.first.author, 'Standard Author');
    });

    test('falls back to content field for author (Gutenberg quirk)', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <content type="text">Jane Austen</content>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');
      expect(feed.entries.first.author, 'Jane Austen');
    });

    test('uses content as author only if short (< 100 chars, no newlines)', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <content type="text">This is a very long content field that is clearly not an author name but rather a description or summary of the book that should not be used as author</content>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');
      expect(feed.entries.first.author, isNull);
    });

    test('does not use content as author if it contains newlines', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <content type="text">Line 1
Line 2
Line 3</content>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');
      expect(feed.entries.first.author, isNull);
    });

    test('prefers author element over content field', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <author>
      <name>Proper Author</name>
    </author>
    <content type="text">Content Author</content>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');
      expect(feed.entries.first.author, 'Proper Author');
    });

    test('returns null when author element is empty', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <author>
      <name></name>
    </author>
    <content type="text">Content Author</content>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');
      expect(feed.entries.first.author, 'Content Author');
    });
  });

  group('summary when the description was the author', () {
    test('uses summary when present', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <summary>This is the summary</summary>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');
      expect(feed.entries.first.summary, 'This is the summary');
    });

    test('does not use content as summary when content is used as author', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <content type="text">Jane Austen</content>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');
      expect(feed.entries.first.author, 'Jane Austen');
      expect(feed.entries.first.summary, isNull);
    });

    test('uses content as summary when not used as author (long content)', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <content type="text">This is a long content field that serves as the summary or description of this particular book from Project Gutenberg</content>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');
      expect(feed.entries.first.author, isNull);
      expect(
        feed.entries.first.summary,
        'This is a long content field that serves as the summary or description of this particular book from Project Gutenberg',
      );
    });

    test('prefers summary over content field', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <author>
      <name>Test Author</name>
    </author>
    <summary>Summary text</summary>
    <content type="text">Content text</content>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');
      expect(feed.entries.first.summary, 'Summary text');
    });
  });

  group('title language suffix', () {
    test('strips known language suffix from non-English title', () {
      final feed = parser.parse(
        feedXmlWithTitle('Gevoel en verstand (Dutch)'),
        'https://gutenberg.org/feed',
      );

      expect(feed.entries.first.title, 'Gevoel en verstand');
    });

    test('strips language suffix with subtitle in title', () {
      final feed = parser.parse(
        feedXmlWithTitle(
          'De Nederlandsche Geslachtsnamen in Oorsprong (Dutch)',
        ),
        'https://gutenberg.org/feed',
      );

      expect(
        feed.entries.first.title,
        'De Nederlandsche Geslachtsnamen in Oorsprong',
      );
    });

    test('does not strip English titles without a suffix', () {
      final feed = parser.parse(
        feedXmlWithTitle('Pride and Prejudice'),
        'https://gutenberg.org/feed',
      );

      expect(feed.entries.first.title, 'Pride and Prejudice');
    });

    test('does not strip non-language parenthesized content', () {
      final feed = parser.parse(
        feedXmlWithTitle('The Art of War (Illustrated)'),
        'https://gutenberg.org/feed',
      );

      expect(feed.entries.first.title, 'The Art of War (Illustrated)');
    });

    test('strips suffix for various known languages', () {
      final cases = <({String rawTitle, String expectedTitle})>[
        (
          rawTitle: 'Le Comte de Monte-Cristo (French)',
          expectedTitle: 'Le Comte de Monte-Cristo',
        ),
        (
          rawTitle: 'Die Verwandlung (German)',
          expectedTitle: 'Die Verwandlung',
        ),
        (rawTitle: 'Don Quijote (Spanish)', expectedTitle: 'Don Quijote'),
      ];

      for (final testCase in cases) {
        final feed = parser.parse(
          feedXmlWithTitle(testCase.rawTitle),
          'https://gutenberg.org/feed',
        );

        expect(feed.entries.first.title, testCase.expectedTitle);
      }
    });

    test('keeps original title when stripping would leave it empty', () {
      final feed = parser.parse(
        feedXmlWithTitle('(Dutch)'),
        'https://gutenberg.org/feed',
      );

      expect(feed.entries.first.title, '(Dutch)');
    });
  });

  group('language beside a title suffix', () {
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

    test('resolves language code from a title suffix', () {
      final feed = parser.parse(
        feedXmlWithTitle('Majoor Frans (Dutch)'),
        'https://gutenberg.org/feed',
      );

      expect(feed.entries.first.title, 'Majoor Frans');
      expect(feed.entries.first.language, 'nl');
    });

    test('dcterms:language wins over a title suffix', () {
      final feed = parser.parse(
        feedWithLanguageElement('Majoor Frans (Dutch)', 'en'),
        'https://gutenberg.org/feed',
      );

      expect(feed.entries.first.title, 'Majoor Frans');
      expect(feed.entries.first.language, 'en');
    });
  });

  group('complete entries', () {
    test('parses typical Gutenberg book entry', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>http://gutenberg.org/ebooks/search.opds</id>
  <title>Project Gutenberg OPDS Catalog</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <author>
    <name>Project Gutenberg</name>
  </author>
  <entry>
    <id>urn:uuid:1342</id>
    <title>Pride and Prejudice</title>
    <content type="text">Jane Austen</content>
    <updated>2024-01-15T10:00:00Z</updated>
    <category label="Fiction" term="fiction"/>
    <category label="Romance" term="romance"/>
    <link rel="http://opds-spec.org/image" href="http://gutenberg.org/cache/epub/1342/pg1342.cover.medium.jpg" type="image/jpeg"/>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/1342.epub3" type="application/epub+zip;version=3"/>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/1342.epub" type="application/epub+zip"/>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/1342-noimages.epub" type="application/epub+zip" title="EPUB (no images)"/>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');

      expect(feed.title, 'Project Gutenberg OPDS Catalog');
      expect(feed.author, 'Project Gutenberg');
      expect(feed.entries, hasLength(1));

      final entry = feed.entries.first;
      expect(entry.title, 'Pride and Prejudice');
      expect(entry.author, 'Jane Austen');
      expect(entry.subjectLabels, ['Fiction', 'Romance']);
      expect(entry.links, hasLength(4));
    });

    test('handles entries with no author information', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Anonymous Work</title>
    <summary>A work with no known author</summary>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/999.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');

      expect(feed.entries.first.author, isNull);
      expect(feed.entries.first.summary, 'A work with no known author');
    });
  });

  group('author parsing', () {
    test('parses author from standard <author><name> element', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Pride and Prejudice</title>
    <author><name>Jane Austen</name></author>
  </entry>
</feed>
''';

      final feed = parser.parse(
        xml,
        'https://www.gutenberg.org/ebooks/search.opds/',
      );
      final entry = feed.entries.first;

      expect(entry.author, 'Jane Austen');
    });

    test('parses author from <content type="text"> (Gutenberg-specific)', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>https://www.gutenberg.org/ebooks/1342.opds</id>
    <title>Pride and Prejudice</title>
    <content type="text">Jane Austen</content>
    <link type="application/atom+xml;profile=opds-catalog" rel="subsection" href="/ebooks/1342.opds"/>
  </entry>
</feed>
''';

      final feed = parser.parse(
        xml,
        'https://www.gutenberg.org/ebooks/search.opds/',
      );
      final entry = feed.entries.first;

      expect(entry.author, 'Jane Austen');
    });

    test('does not use content as author when it is too long', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <content type="text">This is a very long description that contains more than 100 characters and should not be treated as an author name because it is clearly a summary or description of the book content.</content>
  </entry>
</feed>
''';

      final feed = parser.parse(
        xml,
        'https://www.gutenberg.org/ebooks/search.opds/',
      );
      final entry = feed.entries.first;

      expect(entry.author, isNull);
      expect(entry.summary, contains('This is a very long description'));
    });

    test('does not use content as author when it contains newlines', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <content type="text">Line 1
Line 2</content>
  </entry>
</feed>
''';

      final feed = parser.parse(
        xml,
        'https://www.gutenberg.org/ebooks/search.opds/',
      );
      final entry = feed.entries.first;

      expect(entry.author, isNull);
    });

    test('prefers standard author over content', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <author><name>Jane Austen</name></author>
    <content type="text">Charles Dickens</content>
  </entry>
</feed>
''';

      final feed = parser.parse(
        xml,
        'https://www.gutenberg.org/ebooks/search.opds/',
      );
      final entry = feed.entries.first;

      expect(entry.author, 'Jane Austen');
    });
  });

  group('summary handling', () {
    test('does not use content as summary when it was used as author', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Pride and Prejudice</title>
    <content type="text">Jane Austen</content>
  </entry>
</feed>
''';

      final feed = parser.parse(
        xml,
        'https://www.gutenberg.org/ebooks/search.opds/',
      );
      final entry = feed.entries.first;

      expect(entry.author, 'Jane Austen');
      expect(entry.summary, isNull);
    });

    test('uses summary element when available', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Pride and Prejudice</title>
    <content type="text">Jane Austen</content>
    <summary>A classic novel about love and society.</summary>
  </entry>
</feed>
''';

      final feed = parser.parse(
        xml,
        'https://www.gutenberg.org/ebooks/search.opds/',
      );
      final entry = feed.entries.first;

      expect(entry.author, 'Jane Austen');
      expect(entry.summary, 'A classic novel about love and society.');
    });

    test('uses content as summary when it is not used as author', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <author><name>Jane Austen</name></author>
    <content>This is a description of the book.</content>
  </entry>
</feed>
''';

      final feed = parser.parse(
        xml,
        'https://www.gutenberg.org/ebooks/search.opds/',
      );
      final entry = feed.entries.first;

      expect(entry.author, 'Jane Austen');
      expect(entry.summary, 'This is a description of the book.');
    });
  });

  group('complete Gutenberg entry', () {
    test('parses real-world Gutenberg entry correctly', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>https://www.gutenberg.org/ebooks/search.opds/</id>
  <title>Project Gutenberg</title>
  <entry>
    <updated>2026-01-29T16:52:12Z</updated>
    <id>https://www.gutenberg.org/ebooks/1342.opds</id>
    <title>Pride and Prejudice</title>
    <content type="text">Jane Austen</content>
    <link type="application/atom+xml;profile=opds-catalog" rel="subsection" href="/ebooks/1342.opds"/>
    <link type="image/png" rel="http://opds-spec.org/image/thumbnail" href="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="/>
  </entry>
</feed>
''';

      final feed = parser.parse(
        xml,
        'https://www.gutenberg.org/ebooks/search.opds/',
      );

      expect(feed.title, 'Project Gutenberg');
      expect(feed.entries.length, 1);

      final entry = feed.entries.first;
      expect(entry.title, 'Pride and Prejudice');
      expect(entry.author, 'Jane Austen');
      expect(entry.summary, isNull);
      expect(entry.coverUrl, startsWith('data:image/png;base64,'));
      expect(entry.isNavigationEntry, true);
    });
  });
  group('OpdsFeedParser gutenberg - Navigation Entries', () {
    test('distinguishes book entries from navigation entries', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Gutenberg Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:nav-001</id>
    <title>Fiction Section</title>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="subsection" href="http://gutenberg.org/ebooks/fiction" type="application/atom+xml"/>
  </entry>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Pride and Prejudice</title>
    <content type="text">Jane Austen</content>
    <updated>2024-01-15T10:00:00Z</updated>
    <link rel="http://opds-spec.org/acquisition" href="http://gutenberg.org/ebooks/1342.epub" type="application/epub+zip"/>
  </entry>
</feed>''';

      final feed = parser.parse(xml, 'https://gutenberg.org/feed');

      expect(feed.entries, hasLength(2));
      // Navigation entry
      expect(feed.entries[0].links.first.rel, CatalogLinkRel.subsection);
      expect(feed.entries[0].author, isNull);
      // Book entry
      expect(feed.entries[1].links.first.rel, CatalogLinkRel.acquisition);
      expect(feed.entries[1].author, 'Jane Austen');
    });
  });

  group('OpdsFeedParser - the standard dialect applies none of these', () {
    test(
      'leaves the description alone instead of reading an author out of it',
      () {
        const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <content type="text">Jane Austen</content>
  </entry>
</feed>''';

        final entry = standard
            .parse(xml, 'https://example.com/feed')
            .entries
            .first;

        expect(entry.author, isNull);
        expect(entry.summary, 'Jane Austen');
      },
    );

    test('keeps a (Language) title suffix and files no language', () {
      final entry = standard
          .parse(
            feedXmlWithTitle('Gevoel en verstand (Dutch)'),
            'https://example.com/feed',
          )
          .entries
          .first;

      expect(entry.title, 'Gevoel en verstand (Dutch)');
      expect(entry.language, isNull);
    });

    test('synthesizes no audiobook link for a DCMIType Sound entry', () {
      final entry = standard
          .parse(
            File(
              'test/fixtures/opds/handwritten/gutenberg_22946_sound.opds',
            ).readAsStringSync(),
            'https://www.gutenberg.org/ebooks/22946.opds',
          )
          .entries
          .first;

      expect(entry.acquisitionLinks, isEmpty);
    });

    test('the Gutenberg dialect synthesises nothing for it either', () {
      final entry = parser
          .parse(
            File(
              'test/fixtures/opds/handwritten/gutenberg_22946_sound.opds',
            ).readAsStringSync(),
            'https://www.gutenberg.org/ebooks/22946.opds',
          )
          .entries
          .first;

      expect(
        entry.links.where((l) => l.rel == CatalogLinkRel.acquisitionOpenAccess),
        isEmpty,
      );
    });

    test('uses content as summary fallback', () {
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>urn:uuid:test</id>
  <title>Test Feed</title>
  <updated>2024-01-15T12:00:00Z</updated>
  <entry>
    <id>urn:uuid:book-001</id>
    <title>Test Book</title>
    <content>Content as summary fallback</content>
    <updated>2024-01-15T10:00:00Z</updated>
  </entry>
</feed>''';

      final feed = standard.parse(xml, 'https://example.com/feed');

      expect(feed.entries.first.summary, 'Content as summary fallback');
    });
    test('handles entry with content instead of summary', () {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <id>test</id>
  <title>Test</title>
  <entry>
    <id>book-1</id>
    <title>Test Book</title>
    <content>This is the content description.</content>
  </entry>
</feed>
''';

      final feed = standard.parse(xml, 'https://example.com/opds');
      final entry = feed.entries.first;

      expect(entry.summary, 'This is the content description.');
    });
  });

  group('a count where the author goes', () {
    // The recorded cat.audio list, test/fixtures/opds/bodies/6bd693f7e3249f22:
    // every row files its author in <content>, and a row with no author files
    // the download count there instead.
    final rows = recordedFeed(
      'https://www.gutenberg.org/ebooks/search.opds/'
      '?query=cat.audio&sort_order=downloads',
    ).entries;

    CatalogEntry rowTitled(String title) =>
        rows.firstWhere((entry) => entry.title == title);

    test(
      'the row whose description is a count has no author and no summary',
      () {
        // The title loses its "(French)" suffix to readTitle, so this is the
        // title the row reaches the screen with.
        final row = rowTitled('Les mille et une nuits, tome premier');

        expect(row.author, isNull);
        expect(row.summary, isNull);
      },
    );

    test('the row whose description is a name keeps it', () {
      expect(rowTitled('Spoon River Anthology').author, 'Edgar Lee Masters');
    });
  });
}
