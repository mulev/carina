// Adapted from fablum's test/features/opds/models/opds_category_test.dart.
//
// The donor's LCSH/LCC/DCMIType rule does not port — naming three vocabularies
// is naming a dialect, and Phase 22 is where that decision belongs. Carina
// takes `isSubject` as the answer the dialect already reached, and asserts
// only what it does with it.
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

void main() {
  group('displayLabel', () {
    test("is the source's own label where it gave one", () {
      expect(
        catalogSubject('PR', label: 'English literature').displayLabel,
        'English literature',
      );
    });

    test('falls back to the term', () {
      expect(catalogSubject('Love stories').displayLabel, 'Love stories');
      expect(
        catalogSubject('Love stories', label: '').displayLabel,
        'Love stories',
      );
    });
  });

  group('vocabulary', () {
    test('is the last path segment, lower-cased', () {
      expect(
        catalogSubject('PR', scheme: 'http://purl.org/dc/terms/LCC').vocabulary,
        'lcc',
      );
    });

    test('answers the same for a bare spelling and a full address', () {
      expect(catalogSubject('Text', scheme: 'DCMIType').vocabulary, 'dcmitype');
    });

    test('is null where the row names no scheme', () {
      expect(catalogSubject('Love stories').vocabulary, isNull);
      expect(catalogSubject('Love stories', scheme: '').vocabulary, isNull);
    });
  });

  group('isSubject', () {
    test('defaults to true: a plain tag is something the item is about', () {
      expect(catalogSubject('Love stories').isSubject, isTrue);
      expect(
        catalogSubject('Love stories', scheme: 'Whatever').isSubject,
        isTrue,
      );
    });

    test('is false only where the dialect said so', () {
      expect(catalogSubject('Text', isSubject: false).isSubject, isFalse);
    });
  });

  test('equality is every field', () {
    expect(
      catalogSubject('a', label: 'A', scheme: 's'),
      catalogSubject('a', label: 'A', scheme: 's'),
    );
    expect(
      catalogSubject('a', label: 'A', scheme: 's').hashCode,
      catalogSubject('a', label: 'A', scheme: 's').hashCode,
    );
    expect(catalogSubject('a'), isNot(catalogSubject('a', isSubject: false)));
    expect(catalogSubject('a').toString(), contains('CatalogSubject(a'));
  });
}
