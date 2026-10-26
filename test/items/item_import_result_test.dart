// Ported from fablum/test/features/library/models/book_import_result_test.dart
// (154 lines), unchanged except the import path, the vocabulary rename and the
// type parameter. Its forScore sibling, fablum/test/core/models/
// book_import_result_test.dart, ports in Phase 19 with the similarity
// threshold it reads.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_item.dart';

/// A second domain, so the result can be shown to keep two item types apart.
class _Lesson implements CarinaItem {
  const _Lesson(this.id, this.title);

  @override
  final String id;

  @override
  final String title;

  @override
  String? get subtitle => null;

  @override
  CoverSource? get cover => null;

  @override
  ItemKind get kind => const ItemKind(id: 'lesson', displayName: 'Lesson');

  @override
  DateTime get addedAt => DateTime.utc(2026);

  @override
  DateTime? get openedAt => null;
}

void main() {
  group('ItemImportSuccess', () {
    test('holds the imported item', () {
      final item = testItem(id: '1', title: 'Test Item');
      final result = ItemImportSuccess(item);

      expect(result.item, item);
      expect(result.item.id, '1');
      expect(result.item.title, 'Test Item');
    });

    test('is an ItemImportResult', () {
      expect(ItemImportSuccess(testItem()), isA<ItemImportResult<TestItem>>());
    });
  });

  group('ItemImportDuplicate', () {
    test('holds existingItem and copiedFilePath', () {
      final existing = testItem(id: '5', title: 'Existing Item');
      const copied = 'items/copy.epub';

      final result = ItemImportDuplicate(
        existingItem: existing,
        copiedFilePath: copied,
      );

      expect(result.existingItem.id, '5');
      expect(result.existingItem.title, 'Existing Item');
      expect(result.copiedFilePath, copied);
    });

    test('is an ItemImportResult', () {
      final result = ItemImportDuplicate(
        existingItem: testItem(),
        copiedFilePath: 'items/x.epub',
      );

      expect(result, isA<ItemImportResult<TestItem>>());
    });

    test('is neither a success nor a failure', () {
      final result = ItemImportDuplicate(
        existingItem: testItem(),
        copiedFilePath: 'items/x.epub',
      );

      expect(result, isNot(isA<ItemImportSuccess<TestItem>>()));
      expect(result, isNot(isA<ItemImportFailure<TestItem>>()));
    });

    test('defaults confidence to DuplicateConfidence.definitive', () {
      final result = ItemImportDuplicate(
        existingItem: testItem(),
        copiedFilePath: 'items/x.epub',
      );

      expect(result.confidence, DuplicateConfidence.definitive);
    });

    test('accepts explicit confidence values', () {
      final high = ItemImportDuplicate(
        existingItem: testItem(),
        copiedFilePath: 'items/x.epub',
        confidence: DuplicateConfidence.high,
      );
      final low = ItemImportDuplicate(
        existingItem: testItem(),
        copiedFilePath: 'items/x.epub',
        confidence: DuplicateConfidence.low,
      );

      expect(high.confidence, DuplicateConfidence.high);
      expect(low.confidence, DuplicateConfidence.low);
    });
  });

  group('ItemImportFailure', () {
    test('is an ItemImportResult', () {
      expect(
        const ItemImportFailure<TestItem>(),
        isA<ItemImportResult<TestItem>>(),
      );
    });

    test('is distinct from success and duplicate', () {
      const failure = ItemImportFailure<TestItem>();

      expect(failure, isNot(isA<ItemImportSuccess<TestItem>>()));
      expect(failure, isNot(isA<ItemImportDuplicate<TestItem>>()));
    });

    test('carries the error when the caller has one', () {
      const failure = ItemImportFailure<TestItem>(error: 'disk full');

      expect(failure.error, 'disk full');
    });

    test('carries no error by default', () {
      expect(const ItemImportFailure<TestItem>().error, isNull);
    });
  });

  group('ItemImportRefused', () {
    test('carries the app reason and is a failure', () {
      const refused = ItemImportRefused<TestItem>('Offline right now');

      expect(refused.reason, 'Offline right now');
      expect(refused, isA<ItemImportFailure<TestItem>>());
      expect(refused, isA<ItemImportResult<TestItem>>());
    });

    test('accepts a refusal with no reason given', () {
      expect(const ItemImportRefused<TestItem>().reason, isNull);
    });
  });

  group('ItemImportLimitReached', () {
    test('holds the current count, the limit and the attempted count', () {
      const result = ItemImportLimitReached<TestItem>(
        currentCount: 5,
        limit: 5,
        attemptedCount: 2,
      );

      expect(result.currentCount, 5);
      expect(result.limit, 5);
      expect(result.attemptedCount, 2);
    });

    test('defaults the attempted count to one', () {
      const result = ItemImportLimitReached<TestItem>(
        currentCount: 5,
        limit: 5,
      );

      expect(result.attemptedCount, 1);
    });

    test('is a failure, and so an ItemImportResult', () {
      const result = ItemImportLimitReached<TestItem>(
        currentCount: 5,
        limit: 5,
      );

      expect(result, isA<ItemImportFailure<TestItem>>());
      expect(result, isA<ItemImportResult<TestItem>>());
    });
  });

  group('exhaustive matching', () {
    test('a switch matches every subtype with no default arm', () {
      final results = <ItemImportResult<TestItem>>[
        ItemImportSuccess(testItem(id: '1')),
        ItemImportDuplicate(
          existingItem: testItem(),
          copiedFilePath: 'items/x.epub',
        ),
        const ItemImportFailure(),
        const ItemImportRefused('Offline right now'),
        const ItemImportLimitReached(currentCount: 5, limit: 5),
      ];

      final labels = results
          .map(
            (result) => switch (result) {
              ItemImportSuccess() => 'success',
              ItemImportDuplicate() => 'duplicate',
              ItemImportRefused() => 'refused',
              ItemImportLimitReached() => 'limit',
              ItemImportFailure() => 'failure',
            },
          )
          .toList();

      expect(labels, <String>[
        'success',
        'duplicate',
        'failure',
        'refused',
        'limit',
      ]);
    });
  });

  group('the type parameter', () {
    test('a result over one domain is not a result over another', () {
      const lessonResult = ItemImportSuccess(_Lesson('l-1', 'Lesson one'));

      expect(lessonResult, isA<ItemImportResult<_Lesson>>());
      expect(lessonResult, isNot(isA<ItemImportResult<TestItem>>()));
      expect(
        ItemImportSuccess(testItem()),
        isNot(isA<ItemImportResult<_Lesson>>()),
      );
    });

    test('the success keeps the app type, not the contract type', () {
      // Takes a TestItem, not a CarinaItem: this call compiles only while the
      // result hands the app's own type back.
      String titleOf(TestItem item) => item.title;
      final result = ItemImportSuccess(testItem(title: 'Typed'));

      expect(titleOf(result.item), 'Typed');
    });
  });
}
