import 'package:carina/collection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CollectionSelection', () {
    late CollectionSelection selection;
    late int notifications;

    setUp(() {
      notifications = 0;
      selection = CollectionSelection()..addListener(() => notifications++);
    });

    tearDown(() => selection.dispose());

    group('initial state', () {
      test('starts outside edit mode', () {
        expect(selection.isEditing, isFalse);
      });

      test('starts with nothing selected', () {
        expect(selection.selectedIds, isEmpty);
        expect(selection.isEmpty, isTrue);
        expect(selection.length, 0);
      });

      test('reports no id as selected', () {
        expect(selection.isSelected('a'), isFalse);
      });
    });

    group('toggleEditing', () {
      test('enters edit mode and notifies', () {
        selection.toggleEditing();

        expect(selection.isEditing, isTrue);
        expect(notifications, 1);
      });

      test('leaves edit mode on the second call', () {
        selection
          ..toggleEditing()
          ..toggleEditing();

        expect(selection.isEditing, isFalse);
        expect(notifications, 2);
      });

      test('leaving edit mode drops the selection', () {
        selection
          ..toggleEditing()
          ..toggle('a')
          ..toggleEditing();

        expect(selection.selectedIds, isEmpty);
      });
    });

    group('exit', () {
      test('leaves edit mode and clears the selection', () {
        selection
          ..toggleEditing()
          ..toggle('a')
          ..exit();

        expect(selection.isEditing, isFalse);
        expect(selection.selectedIds, isEmpty);
      });

      test('is silent when there is nothing to leave', () {
        selection.exit();

        expect(notifications, 0);
      });
    });

    group('selection', () {
      test('toggle adds then removes one id, notifying each time', () {
        selection.toggle('a');
        expect(selection.selectedIds, {'a'});
        expect(selection.isSelected('a'), isTrue);

        selection.toggle('a');
        expect(selection.selectedIds, isEmpty);
        expect(notifications, 2);
      });

      test('selectAll replaces the selection', () {
        selection
          ..toggle('a')
          ..selectAll(['b', 'c']);

        expect(selection.selectedIds, {'b', 'c'});
        expect(selection.length, 2);
      });

      test('clear empties the selection and notifies once', () {
        selection
          ..selectAll(['a', 'b'])
          ..clear();

        expect(selection.selectedIds, isEmpty);
        expect(notifications, 2);
      });

      test('clear is silent when nothing is selected', () {
        selection.clear();

        expect(notifications, 0);
      });

      test('forget drops a selected id and notifies', () {
        selection
          ..selectAll(['a', 'b'])
          ..forget('a');

        expect(selection.selectedIds, {'b'});
        expect(notifications, 2);
      });

      test('forget is silent for an id that was never selected', () {
        selection
          ..selectAll(['a'])
          ..forget('b');

        expect(notifications, 1);
      });

      test('selectedIds is unmodifiable', () {
        selection.toggle('a');

        expect(() => selection.selectedIds.add('b'), throwsUnsupportedError);
      });
    });

    test('a disposed selection notifies no one', () {
      final disposed = CollectionSelection()..dispose();

      expect(disposed.toggleEditing, throwsFlutterError);
    });
  });
}
