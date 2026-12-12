// Ported from fablum's
// `test/features/home/controllers/library_search_controller_test.dart`, all 20
// cases. The donor waited on the real clock rather than a fake one, and so
// does this: the debounce is the behaviour under test.
import 'package:carina/collection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The donor's debounce plus enough slack for a loaded machine.
  const pastDebounce = Duration(milliseconds: 150);

  group('CollectionSearchController', () {
    late CollectionSearchController controller;

    setUp(() {
      controller = CollectionSearchController();
    });

    tearDown(() {
      controller.dispose();
    });

    group('initial state', () {
      test('search is not active initially', () {
        expect(controller.isActive, isFalse);
      });

      test('query is empty initially', () {
        expect(controller.query, isEmpty);
      });

      test('has no valid query initially', () {
        expect(controller.hasValidQuery, isFalse);
      });
    });

    group('toggle', () {
      test('activates search when inactive', () {
        controller.toggle();

        expect(controller.isActive, isTrue);
      });

      test('deactivates search when active', () {
        controller
          ..toggle()
          ..toggle();

        expect(controller.isActive, isFalse);
      });

      test('clears the query when deactivating', () async {
        controller
          ..toggle()
          ..updateQuery('test query');
        await Future<void>.delayed(pastDebounce);
        expect(controller.query, 'test query');

        controller.toggle();

        expect(controller.query, isEmpty);
      });

      test('notifies listeners when toggling', () {
        var notifications = 0;
        controller
          ..addListener(() => notifications++)
          ..toggle();

        expect(notifications, greaterThan(0));
      });
    });

    group('updateQuery', () {
      test('updates the query after the debounce delay', () async {
        controller.updateQuery('new query');
        expect(controller.query, isEmpty);

        await Future<void>.delayed(pastDebounce);

        expect(controller.query, 'new query');
      });

      test('invokes the callback after the debounce', () async {
        var invoked = false;

        controller.updateQuery('test', onChanged: () => invoked = true);
        expect(invoked, isFalse);

        await Future<void>.delayed(pastDebounce);

        expect(invoked, isTrue);
      });

      test('cancels the previous debounce when called again', () async {
        controller.updateQuery('first');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        controller.updateQuery('second');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        controller.updateQuery('third');
        await Future<void>.delayed(pastDebounce);

        expect(controller.query, 'third');
      });

      test('notifies listeners after the debounce', () async {
        var notifications = 0;
        controller
          ..addListener(() => notifications++)
          ..updateQuery('query');
        await Future<void>.delayed(pastDebounce);

        expect(notifications, greaterThan(0));
      });
    });

    group('clear', () {
      test('clears the query', () async {
        controller.updateQuery('test');
        await Future<void>.delayed(pastDebounce);
        expect(controller.query, isNotEmpty);

        controller.clear();

        expect(controller.query, isEmpty);
      });

      test('cancels a pending debounce', () async {
        controller
          ..updateQuery('test')
          ..clear();

        await Future<void>.delayed(pastDebounce);

        expect(controller.query, isEmpty);
      });

      test('notifies listeners', () {
        var notifications = 0;
        controller
          ..addListener(() => notifications++)
          ..clear();

        expect(notifications, greaterThan(0));
      });
    });

    group('hasValidQuery', () {
      test('is false for an empty query', () async {
        controller.updateQuery('');
        await Future<void>.delayed(pastDebounce);

        expect(controller.hasValidQuery, isFalse);
      });

      test('is false for a whitespace-only query', () async {
        controller.updateQuery('   ');
        await Future<void>.delayed(pastDebounce);

        expect(controller.hasValidQuery, isFalse);
      });

      test('is false for a 1-character query', () async {
        controller.updateQuery('a');
        await Future<void>.delayed(pastDebounce);

        expect(controller.hasValidQuery, isFalse);
      });

      test('is false for a 2-character query', () async {
        controller.updateQuery('ab');
        await Future<void>.delayed(pastDebounce);

        expect(controller.hasValidQuery, isFalse);
      });

      test('is true for a 3-character query', () async {
        controller.updateQuery('abc');
        await Future<void>.delayed(pastDebounce);

        expect(controller.hasValidQuery, isTrue);
      });

      test('is true for a longer query', () async {
        controller.updateQuery('test query');
        await Future<void>.delayed(pastDebounce);

        expect(controller.hasValidQuery, isTrue);
      });

      test('trims whitespace when validating', () async {
        controller.updateQuery('  abc  ');
        await Future<void>.delayed(pastDebounce);

        expect(controller.hasValidQuery, isTrue);
      });
    });

    group('dispose', () {
      test('cancels the debounce timer', () async {
        final disposable = CollectionSearchController()
          ..updateQuery('test')
          ..dispose();
        await Future<void>.delayed(pastDebounce);

        expect(disposable.query, isEmpty);
      });

      test('can be called safely', () {
        CollectionSearchController().dispose();
      });
    });

    // No donor: fablum hard-coded the 3-character floor, and a collection of
    // two-letter call signs would never search at all.
    test('a shorter floor validates a shorter query', () async {
      final short = CollectionSearchController(minQueryLength: 1);
      addTearDown(short.dispose);

      short.updateQuery('a');
      await Future<void>.delayed(pastDebounce);

      expect(short.hasValidQuery, isTrue);
    });
  });
}
