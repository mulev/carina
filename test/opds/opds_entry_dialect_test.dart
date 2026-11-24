import 'package:carina/opds.dart';
import 'package:flutter_test/flutter_test.dart';

/// The readings the package itself ships, exercised directly rather than
/// through a whole feed: plain strings in, readings out.
///
/// A catalog's own readings are asserted in the app that owns them — the
/// Gutenberg ones in fablum's
/// `test/features/opds/services/parsers/gutenberg_entry_dialect_test.dart`.
void main() {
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

    test('splits nothing — the description comes back whole', () {
      const markup =
          '<p>Summary: a lead the catalog wrote.</p>'
          '<p>EBook No.: 1342</p>';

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
