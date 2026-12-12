// Ported from the `isSubject` group of fablum's
// test/features/opds/models/opds_category_test.dart (lines 8–80).
//
// The rule is about the scheme a catalog files a category under, never about
// the words in the term. One catalog's item page sends all three kinds at
// once, which is why the rule has to exist at all. The donor's `displayLabel`
// and equality groups stay with Phase 21's `CatalogSubject`.
import 'package:carina/opds.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isSubject', () {
    test('LCSH is a subject, as a full URI and as the bare spelling', () {
      expect(
        OpdsSubjectVocabulary.isSubject('http://purl.org/dc/terms/LCSH'),
        isTrue,
      );
      expect(OpdsSubjectVocabulary.isSubject('LCSH'), isTrue);
    });

    test('LCC is a shelf code, not a subject', () {
      expect(
        OpdsSubjectVocabulary.isSubject('http://purl.org/dc/terms/LCC'),
        isFalse,
      );
      expect(OpdsSubjectVocabulary.isSubject('LCC'), isFalse);
    });

    test('DCMIType is a media type, not a subject', () {
      expect(
        OpdsSubjectVocabulary.isSubject('http://purl.org/dc/terms/DCMIType'),
        isFalse,
      );
      expect(OpdsSubjectVocabulary.isSubject('DCMIType'), isFalse);
    });

    test('no scheme at all is a subject', () {
      expect(OpdsSubjectVocabulary.isSubject(null), isTrue);
    });

    test('an empty scheme is a subject', () {
      expect(OpdsSubjectVocabulary.isSubject(''), isTrue);
    });

    test('an unknown scheme is a subject', () {
      expect(
        OpdsSubjectVocabulary.isSubject('http://example.org/BISAC'),
        isTrue,
      );
    });
  });

  group('vocabularyOf', () {
    test('is the last path segment, lower-cased', () {
      expect(
        OpdsSubjectVocabulary.vocabularyOf('http://purl.org/dc/terms/DCMIType'),
        'dcmitype',
      );
      expect(OpdsSubjectVocabulary.vocabularyOf('LCC'), 'lcc');
    });

    test('is null where the category names no scheme at all', () {
      expect(OpdsSubjectVocabulary.vocabularyOf(null), isNull);
      expect(OpdsSubjectVocabulary.vocabularyOf(''), isNull);
    });

    test('a trailing slash does not make the vocabulary empty', () {
      expect(
        OpdsSubjectVocabulary.vocabularyOf('http://purl.org/dc/terms/LCC/'),
        'lcc',
      );
    });
  });
}
