// Ported from the `BookProgressRepository write coalescing` group of fablum's
// `test/features/home/repository/book_progress_repository_test.dart:127-275`.
// The six cases port one for one; `bookId: 1` becomes `itemId: 'i1'` and the
// `readingProgress` JSON becomes an app-column map, because the rule is about
// any high-frequency partial write to one item, not about reading.
//
// The donor stamped a sentinel into the row to prove the dropped call never
// reached SQLite. Here the decision *is* the return value, so the assertion is
// direct and the suite needs no database at all. The `totalProgression`
// assertions stay behind with reading position, which is Phase 20's.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  var now = DateTime.utc(2026);

  setUp(() => now = DateTime.utc(2026));

  ItemWriteCoalescer coalescer(Duration window) =>
      ItemWriteCoalescer(minWriteInterval: window, clock: () => now);

  const window = Duration(minutes: 1);
  const first = {'progress': '0.1'};
  const second = {'progress': '0.2'};

  test('drops a repeat of the values already stored', () {
    final subject = coalescer(Duration.zero);
    expect(subject.shouldWrite('i1', first), isTrue);
    subject.recordWrite('i1', first);

    expect(subject.shouldWrite('i1', first), isFalse);
  });

  test('drops new values that arrive inside the window', () {
    final subject = coalescer(window);
    expect(subject.shouldWrite('i1', first), isTrue);
    subject.recordWrite('i1', first);

    expect(subject.shouldWrite('i1', second), isFalse);
  });

  test('writes a forced call inside the window', () {
    final subject = coalescer(window)..recordWrite('i1', first);

    expect(subject.shouldWrite('i1', second, force: true), isTrue);
  });

  test('throttles values that carry a null inside the window', () {
    // Regression: a nullable column — a resume token — used to be read as a
    // "clear" and skip the window, which turned the throttle off for every
    // token-less position a reader writes.
    final subject = coalescer(window)..recordWrite('i1', first);

    expect(subject.shouldWrite('i1', const {'progress': null}), isFalse);
  });

  test('writes for another item inside the window', () {
    final subject = coalescer(window)..recordWrite('i1', first);

    expect(subject.shouldWrite('i2', second), isTrue);
  });

  test('writes new values once the window has elapsed', () {
    final subject = coalescer(window)..recordWrite('i1', first);

    now = now.add(window);

    expect(subject.shouldWrite('i1', second), isTrue);
  });

  test('a repeat stays dropped however long the window has been open', () {
    final subject = coalescer(window)..recordWrite('i1', first);

    now = now.add(const Duration(hours: 1));

    expect(subject.shouldWrite('i1', first), isFalse);
  });

  test('compares values by content, not by identity', () {
    final subject = coalescer(Duration.zero)
      ..recordWrite('i1', {'progress': '0.1', 'pages': 3});

    expect(subject.shouldWrite('i1', {'progress': '0.1', 'pages': 3}), isFalse);
    expect(subject.shouldWrite('i1', {'progress': '0.1', 'pages': 4}), isTrue);
  });
}
