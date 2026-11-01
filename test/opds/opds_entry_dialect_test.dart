import 'dart:io';

import 'package:carina/opds.dart';
import 'package:flutter_test/flutter_test.dart';

/// The readings that belong to one catalog, exercised directly rather than
/// through a whole feed. Titles and authors are plain strings in, readings
/// out. The description split takes markup, so those cases read the catalog's
/// own recorded blocks — through the *standard* dialect, which leaves them
/// whole.
void main() {
  const gutenberg = GutenbergEntryDialect();
  const standard = StandardEntryDialect();

  group('the readings', () {
    test('an author reading names no content flag and is not one', () {
      const read = OpdsAuthorReading(author: 'Austen');

      expect(read.author, 'Austen');
      expect(read.contentIsAuthor, isFalse);
    });

    test('a title reading names no language and discloses none', () {
      const read = OpdsTitleReading(title: 'Persuasion');

      expect(read.title, 'Persuasion');
      expect(read.languageCode, isNull);
    });

    test('a description reading names nothing and holds nothing', () {
      const read = OpdsDescriptionReading();

      expect(read.lead, isNull);
      expect(read.details, isNull);
    });
  });

  group('GutenbergEntryDialect.readTitle', () {
    test('a trailing known language name is the language, and it leaves the '
        'title', () {
      final read = gutenberg.readTitle('Gevoel en verstand (French)');

      expect(read.title, 'Gevoel en verstand');
      expect(read.languageCode, 'fr');
    });

    test('an ordinary parenthetical is the catalog\'s own words', () {
      final read = gutenberg.readTitle('The Tempest (Annotated)');

      expect(read.title, 'The Tempest (Annotated)');
      expect(read.languageCode, isNull);
    });

    test('stripping that would empty the title strips nothing', () {
      final read = gutenberg.readTitle('(Dutch)');

      expect(read.title, '(Dutch)');
      expect(read.languageCode, isNull);
    });
  });

  group('GutenbergEntryDialect.readAuthor', () {
    test('an empty author name with a short single-line description is the '
        'author filed in the description', () {
      final read = gutenberg.readAuthor(authorName: '', content: 'Jane Austen');

      expect(read.author, 'Jane Austen');
      expect(read.contentIsAuthor, isTrue);
    });

    test('a long description is a blurb, not a name', () {
      final blurb = 'x' * 101;

      final read = gutenberg.readAuthor(authorName: null, content: blurb);

      expect(read.author, isNull);
      expect(read.contentIsAuthor, isFalse);
    });

    test('a description broken over lines is a blurb, not a name', () {
      final read = gutenberg.readAuthor(
        authorName: null,
        content: 'two\nlines',
      );

      expect(read.author, isNull);
      expect(read.contentIsAuthor, isFalse);
    });

    test('a real author name wins and the description stays the summary', () {
      final read = gutenberg.readAuthor(
        authorName: 'Jane Austen',
        content: 'A novel.',
      );

      expect(read.author, 'Jane Austen');
      expect(read.contentIsAuthor, isFalse);
    });

    test(
      'a count is not a name, and the name beside it in the same feed still is',
      () {
        // Both strings are rows of the recorded cat.audio list,
        // test/fixtures/opds/bodies/6bd693f7e3249f22.
        final count = gutenberg.readAuthor(
          authorName: '',
          content: '19052 downloads',
        );
        final name = gutenberg.readAuthor(
          authorName: '',
          content: 'Edgar Lee Masters',
        );

        expect(count.author, isNull);
        // True, not false: the parser publishes <content> as the summary
        // exactly when this is false, so false would move the count from the
        // author line to the description.
        expect(count.contentIsAuthor, isTrue);
        expect(name.author, 'Edgar Lee Masters');
        expect(name.contentIsAuthor, isTrue);
      },
    );

    test('a count in another language is a count by its shape', () {
      final read = gutenberg.readAuthor(
        authorName: null,
        content: '19.052 descargas',
      );

      expect(read.author, isNull);
      expect(read.contentIsAuthor, isTrue);
    });

    test('a name that opens with digits is still a name', () {
      final read = gutenberg.readAuthor(authorName: null, content: '50 Cent');

      expect(read.author, '50 Cent');
      expect(read.contentIsAuthor, isTrue);
    });

    test('a count is never the summary, even beside a named author', () {
      final read = gutenberg.readAuthor(
        authorName: 'Jane Austen',
        content: '19052 downloads',
      );

      expect(read.author, 'Jane Austen');
      expect(read.contentIsAuthor, isTrue);
    });
  });

  group('StandardEntryDialect', () {
    test('reads the title exactly as the catalog wrote it', () {
      final read = standard.readTitle('Gevoel en verstand (French)');

      expect(read.title, 'Gevoel en verstand (French)');
      expect(read.languageCode, isNull);
    });

    test('never reads the description as an author', () {
      final read = standard.readAuthor(
        authorName: null,
        content: 'Jane Austen',
      );

      expect(read.author, isNull);
      expect(read.contentIsAuthor, isFalse);
    });

    test('publishes the author name it was given', () {
      final read = standard.readAuthor(
        authorName: 'Jane Austen',
        content: 'A novel.',
      );

      expect(read.author, 'Jane Austen');
      expect(read.contentIsAuthor, isFalse);
    });
  });

  group('GutenbergEntryDialect.splitDescription', () {
    /// The description block as the catalog sent it, read through the
    /// *standard* dialect so the fixture arrives unsplit.
    String recordedMarkup(String file, String url) =>
        OpdsFeedParser(dialect: const StandardEntryDialect())
            .parse(
              File('test/fixtures/opds/bodies/$file').readAsStringSync(),
              url,
            )
            .entries
            .first
            .descriptionMarkup!;

    String prideAndPrejudice() => recordedMarkup(
      '09aa40f788db45a1',
      'https://www.gutenberg.org/ebooks/1342.opds',
    );

    test('the lead is the summary the catalog wrote, with its label gone', () {
      final split = gutenberg.splitDescription(prideAndPrejudice());

      expect(
        split.lead,
        contains('by Jane Austen is a novel published in 1813'),
      );
      expect(
        split.lead,
        contains('(This is an automatically generated summary.)'),
      );
      expect(split.lead, isNot(contains('Summary:')));
    });

    test('the lead carries no apparatus', () {
      final split = gutenberg.splitDescription(prideAndPrejudice());

      // `contains` is false for null, so the negatives below would all pass
      // on a null lead.
      expect(split.lead, contains('Elizabeth Bennet'));
      expect(split.lead, isNot(contains('EBook No.')));
      expect(split.lead, isNot(contains('Rights:')));
      expect(split.lead, isNot(contains('Subject:')));
    });

    test('the details are everything else, and never the summary', () {
      final split = gutenberg.splitDescription(prideAndPrejudice());

      expect(split.details, contains('EBook No.: 1342'));
      expect(split.details, contains('Rights: Public domain in the USA.'));
      expect(split.details, contains('This edition had all images removed.'));
      expect(
        split.details,
        isNot(contains('by Jane Austen is a novel published in 1813')),
      );
    });

    test('the summary is in exactly one of the two', () {
      final split = gutenberg.splitDescription(prideAndPrejudice());

      expect(
        '(This is an automatically generated summary.)'
            .allMatches('${split.lead}${split.details}')
            .length,
        1,
      );
    });

    test('a book in another language is split by the same label', () {
      final split = gutenberg.splitDescription(
        recordedMarkup(
          '1e1dc57e76c2d72b',
          'https://www.gutenberg.org/ebooks/23759.opds',
        ),
      );

      expect(split.lead, isNotNull);
      expect(split.lead, isNot(contains('Summary:')));
      expect(split.details, contains('EBook No.: 23759'));
    });

    test('a block with no summary paragraph is all detail', () {
      // 102 of the 376 recorded blocks are this: the same generated
      // apparatus, for a book the catalog wrote no summary for.
      final split = gutenberg.splitDescription(
        recordedMarkup(
          'c1c79791dfbc81e2',
          'https://www.gutenberg.org/ebooks/79632.opds',
        ),
      );

      expect(split.lead, isNull);
      expect(split.details, contains('Title:'));
      expect(split.details, contains('Credits:'));
    });

    test('a description with no paragraphs at all is handed back whole', () {
      final split = gutenberg.splitDescription('Just prose.');

      expect(split.lead, 'Just prose.');
      expect(split.details, isNull);
    });

    test('markup nothing can parse is handed back whole', () {
      final split = gutenberg.splitDescription('<p>unclosed');

      expect(split.lead, '<p>unclosed');
      expect(split.details, isNull);
    });

    test('the standard dialect splits nothing', () {
      final markup = prideAndPrejudice();
      final split = standard.splitDescription(markup);

      expect(split.lead, markup);
      expect(split.details, isNull);
    });
  });

  group('OpdsCatalogSource.defaultDialects', () {
    test('the gutenberg key gets Gutenberg\'s readings', () {
      expect(
        OpdsCatalogSource.defaultDialects['gutenberg'],
        isA<GutenbergEntryDialect>(),
      );
    });

    test('the standard key gets none of them', () {
      expect(
        OpdsCatalogSource.defaultDialects['standard'],
        isA<StandardEntryDialect>(),
      );
    });

    test('those two keys are the whole of what carina ships', () {
      expect(OpdsCatalogSource.defaultDialects.keys, ['standard', 'gutenberg']);
    });
  });
}
