// Ports the scoring half of fablum's `test/core/data/similar_book_search_test
// .dart` (11 cases) and the duplicate group of
// `test/features/library/services/book_import_coordinator_test.dart` (9).
// Candidates come from the injected `loadExisting` rather than a stub
// repository or a mock `Database`, and `Book` fixtures become `CarinaItem`
// fixtures with `subtitle` where the donor used `author`.
import 'package:carina/acquisition.dart';
import 'package:carina/items.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_item.dart';

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  DuplicateScan<TestItem> scanOver(
    List<TestItem> existing, {
    Map<String, ItemFingerprint> fingerprints = const {},
    bool compareTitles = true,
  }) => DuplicateScan(
    loadExisting: () async => existing,
    fingerprintOf: (item) => fingerprints[item.id] ?? ItemFingerprint.none,
    compareTitles: compareTitles,
  );

  group('ItemFingerprint', () {
    test('none carries neither piece of evidence', () {
      expect(ItemFingerprint.none.contentHash, isNull);
      expect(ItemFingerprint.none.externalId, isNull);
      expect(ItemFingerprint.none.isEmpty, isTrue);
    });

    test('a hash alone is evidence', () {
      const fingerprint = ItemFingerprint(contentHash: 'abc');

      expect(fingerprint.isEmpty, isFalse);
    });

    test('an external identifier alone is evidence', () {
      const fingerprint = ItemFingerprint(externalId: 'urn:isbn:1');

      expect(fingerprint.isEmpty, isFalse);
    });
  });

  group('DuplicateScan.find', () {
    test('a content hash match is definitive', () async {
      final stored = testItem(id: 'stored', title: 'Pride and Prejudice');
      final scan = scanOver(
        [stored],
        fingerprints: {'stored': const ItemFingerprint(contentHash: 'h1')},
      );

      final match = await scan.find(
        incoming: const ItemFingerprint(contentHash: 'h1'),
      );

      expect(match?.item, same(stored));
      expect(match?.confidence, DuplicateConfidence.definitive);
    });

    test('an external identifier match is definitive', () async {
      final stored = testItem(id: 'stored', title: 'Pride and Prejudice');
      final scan = scanOver(
        [stored],
        fingerprints: {'stored': const ItemFingerprint(externalId: 'urn:1')},
      );

      final match = await scan.find(
        incoming: const ItemFingerprint(
          contentHash: 'other',
          externalId: 'urn:1',
        ),
      );

      expect(match?.item, same(stored));
      expect(match?.confidence, DuplicateConfidence.definitive);
    });

    test('a hash match wins over a title the scorer likes better', () async {
      final hashed = testItem(id: 'hashed', title: 'Something Else Entirely');
      final titled = testItem(id: 'titled', title: 'Pride and Prejudice');
      final scan = scanOver(
        [titled, hashed],
        fingerprints: {'hashed': const ItemFingerprint(contentHash: 'h1')},
      );

      final match = await scan.find(
        incoming: const ItemFingerprint(contentHash: 'h1'),
        title: 'Pride and Prejudice',
      );

      expect(match?.item, same(hashed));
      expect(match?.confidence, DuplicateConfidence.definitive);
    });

    test('nothing matches an empty collection', () async {
      final scan = scanOver([]);

      expect(
        await scan.find(
          incoming: const ItemFingerprint(contentHash: 'h1'),
          title: 'Pride and Prejudice',
        ),
        isNull,
      );
    });

    test('a candidate below the threshold is no match', () async {
      final scan = scanOver([
        testItem(id: 'stored', title: 'Moby-Dick', subtitle: 'Herman Melville'),
      ]);

      expect(
        await scan.find(
          incoming: ItemFingerprint.none,
          title: 'Pride and Prejudice',
          subtitle: 'Jane Austen',
        ),
        isNull,
      );
    });

    test('an exact title and subtitle scores high confidence', () async {
      final stored = testItem(
        id: 'stored',
        title: 'Pride and Prejudice',
        subtitle: 'Jane Austen',
      );
      final scan = scanOver([stored]);

      final match = await scan.find(
        incoming: ItemFingerprint.none,
        title: 'Pride and Prejudice',
        subtitle: 'Jane Austen',
      );

      expect(match?.item, same(stored));
      expect(match?.confidence, DuplicateConfidence.high);
    });

    test('a weaker match scores low confidence', () async {
      final stored = testItem(
        id: 'stored',
        title: 'Frankenstein Unbound',
        subtitle: 'Mary Shelley',
      );
      final scan = scanOver([stored]);

      final match = await scan.find(
        incoming: ItemFingerprint.none,
        title: 'Frankenstein',
        subtitle: 'Mary Shelley',
      );

      expect(match?.item, same(stored));
      expect(match?.confidence, DuplicateConfidence.low);
    });

    test('subtitles after a semicolon are stripped before comparing', () async {
      final shelley = testItem(
        id: 'stored',
        title: 'Frankenstein',
        subtitle: 'Mary Shelley',
      );
      final scan = scanOver([shelley]);

      final match = await scan.find(
        incoming: ItemFingerprint.none,
        title: 'Frankenstein; Or, The Modern Prometheus',
        subtitle: 'Mary Shelley',
      );

      expect(match?.item, same(shelley));
    });

    test('the first of two equally scoring candidates wins', () async {
      final first = testItem(
        id: 'first',
        title: 'Pride and Prejudice',
        subtitle: 'Jane Austen',
      );
      final second = testItem(
        id: 'second',
        title: 'Pride and Prejudice',
        subtitle: 'Jane Austen',
      );
      final scan = scanOver([first, second]);

      final match = await scan.find(
        incoming: ItemFingerprint.none,
        title: 'Pride and Prejudice',
        subtitle: 'Jane Austen',
      );

      expect(match?.item, same(first));
    });

    test('the highest-scoring candidate wins', () async {
      final exact = testItem(
        id: 'exact',
        title: 'Pride and Prejudice',
        subtitle: 'Jane Austen',
      );
      final near = testItem(
        id: 'near',
        title: 'Pride and Prejudice!',
        subtitle: 'Jane Austen',
      );
      final scan = scanOver([near, exact]);

      final match = await scan.find(
        incoming: ItemFingerprint.none,
        title: 'Pride and Prejudice',
        subtitle: 'Jane Austen',
      );

      expect(match?.item, same(exact));
    });

    test('a misspelled stored title is still found', () async {
      final misspelled = testItem(
        id: 'stored',
        title: 'Frankenstien',
        subtitle: 'Mary Shelley',
      );
      final scan = scanOver([misspelled]);

      final match = await scan.find(
        incoming: ItemFingerprint.none,
        title: 'Frankenstein',
        subtitle: 'Mary Shelley',
      );

      expect(match?.item, same(misspelled));
    });

    test('the length-gap prefilter follows the live threshold', () async {
      final unbound = testItem(
        id: 'stored',
        title: 'Frankenstein Unbound',
        subtitle: 'Mary Shelley',
      );
      final scan = scanOver([unbound]);

      expect(
        (await scan.find(
          incoming: ItemFingerprint.none,
          title: 'Frankenstein',
          subtitle: 'Mary Shelley',
        ))?.item,
        same(unbound),
      );

      StringSimilarityConfig.lowConfidenceThreshold = 0.95;
      addTearDown(() => StringSimilarityConfig.lowConfidenceThreshold = 0.65);

      expect(
        await scan.find(
          incoming: ItemFingerprint.none,
          title: 'Frankenstein',
          subtitle: 'Mary Shelley',
        ),
        isNull,
      );
    });

    test('a null title skips the similarity pass', () async {
      final scan = scanOver([
        testItem(id: 'stored', title: 'Pride and Prejudice'),
      ]);

      expect(await scan.find(incoming: ItemFingerprint.none), isNull);
    });

    test('compareTitles false skips the similarity pass', () async {
      final scan = scanOver([
        testItem(
          id: 'stored',
          title: 'Pride and Prejudice',
          subtitle: 'Jane Austen',
        ),
      ], compareTitles: false);

      expect(
        await scan.find(
          incoming: ItemFingerprint.none,
          title: 'Pride and Prejudice',
          subtitle: 'Jane Austen',
        ),
        isNull,
      );
    });

    test('an item with no fingerprint is never a hash match', () async {
      final scan = scanOver([testItem(id: 'stored', title: 'Stored')]);

      expect(
        await scan.find(incoming: const ItemFingerprint(contentHash: 'h1')),
        isNull,
      );
    });
  });
}
