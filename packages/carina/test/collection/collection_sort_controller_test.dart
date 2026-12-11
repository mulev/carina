// Ported from fablum's
// `test/features/home/controllers/library_sort_controller_test.dart`: 18 of
// its 19 cases. The 19th opened the menu, which carina's controller no longer
// does — it moved to `collection_sort_menu_test.dart`.
//
// The donor mocked its preference service with mockito. A hand-written fake
// is smaller here and records exactly the two things the cases ask about: how
// many writes happened, and with what.
import 'package:carina/collection.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records every read and write a [CollectionSortController] makes.
class FakeSortPreferences implements CollectionSortPreferences {
  /// Creates a fake that answers [loadField] with [storedField] and
  /// [loadDirection] with [storedDirection].
  FakeSortPreferences({this.storedField, this.storedDirection});

  /// What [loadField] resolves to. Null falls back to the first declared
  /// field, as the real implementation does for an unknown id.
  CollectionSortField? storedField;

  /// What [loadDirection] resolves to. Null answers the field's default.
  SortDirection? storedDirection;

  /// Every field handed to [saveField], in call order.
  final savedFields = <CollectionSortField>[];

  /// Every pair handed to [saveDirection], in call order.
  final savedDirections = <(CollectionSortField, SortDirection)>[];

  @override
  String get keyPrefix => 'fake';

  @override
  Future<CollectionSortField> loadField(
    List<CollectionSortField> fields,
  ) async => storedField ?? fields.first;

  @override
  Future<SortDirection> loadDirection(CollectionSortField field) async =>
      storedDirection ?? field.defaultDirection;

  @override
  Future<void> saveField(CollectionSortField field) async =>
      savedFields.add(field);

  @override
  Future<void> saveDirection(
    CollectionSortField field,
    SortDirection direction,
  ) async => savedDirections.add((field, direction));
}

void main() {
  final dateAdded = CollectionSortField(
    id: 'dateAdded',
    label: (_) => 'Date Added',
  );
  final title = CollectionSortField(
    id: 'title',
    label: (_) => 'Title',
    defaultDirection: SortDirection.ascending,
  );
  final lastOpened = CollectionSortField(
    id: 'lastOpened',
    label: (_) => 'Last Opened',
    directionLocked: true,
  );
  final progress = CollectionSortField(
    id: 'progress',
    label: (_) => 'Progress',
  );
  final fields = [dateAdded, title, lastOpened, progress];

  group('CollectionSortController', () {
    late FakeSortPreferences preferences;
    late CollectionSortController controller;

    setUp(() {
      preferences = FakeSortPreferences();
      controller = CollectionSortController(
        fields: fields,
        preferences: preferences,
      );
    });

    tearDown(() {
      controller.dispose();
    });

    group('initial state', () {
      test('can be created without naming a preference store', () {
        final plain = CollectionSortController(fields: fields);

        expect(plain.spec.field, dateAdded);
        expect(plain.spec.direction, SortDirection.descending);

        plain.dispose();
      });

      test('starts on the first declared field at its default', () {
        expect(controller.spec.field, dateAdded);
        expect(controller.spec.direction, SortDirection.descending);
      });

      test('exposes the fields it was declared with', () {
        expect(controller.fields, fields);
      });
    });

    group('load', () {
      test('loads the stored field and direction', () async {
        preferences
          ..storedField = title
          ..storedDirection = SortDirection.ascending;

        await controller.load();

        expect(controller.spec.field, title);
        expect(controller.spec.direction, SortDirection.ascending);
      });

      test('loads a direction-locked field at its default', () async {
        preferences
          ..storedField = lastOpened
          ..storedDirection = SortDirection.descending;

        await controller.load();

        expect(controller.spec.field, lastOpened);
        expect(controller.spec.direction, SortDirection.descending);
      });

      test('notifies listeners after loading', () async {
        var notifications = 0;
        controller.addListener(() => notifications++);
        preferences
          ..storedField = title
          ..storedDirection = SortDirection.ascending;

        await controller.load();

        expect(notifications, greaterThan(0));
      });

      // No donor: fablum's enum could not shrink between releases, an
      // app-declared list can.
      test(
        'falls back to the first field when the stored id is gone',
        () async {
          await controller.load();

          expect(controller.spec.field, dateAdded);
        },
      );
    });

    group('select', () {
      test('moves to the chosen field at its default direction', () async {
        final changed = await controller.select(title);

        expect(changed, isTrue);
        expect(controller.spec.field, title);
        expect(controller.spec.direction, SortDirection.ascending);
      });

      test('writes the new field and direction through', () async {
        await controller.select(lastOpened);

        expect(preferences.savedFields, [lastOpened]);
        expect(preferences.savedDirections, [
          (lastOpened, SortDirection.descending),
        ]);
      });

      test('returns false when the selection resolves to no change', () async {
        // A direction-locked field always resolves to its own default, so
        // asking for it twice is the selection that changes nothing.
        expect(await controller.select(lastOpened), isTrue);
        expect(await controller.select(lastOpened), isFalse);
      });

      test('does not write when the selection resolves to no change', () async {
        await controller.select(lastOpened);
        preferences.savedFields.clear();
        preferences.savedDirections.clear();

        await controller.select(lastOpened);

        expect(preferences.savedFields, isEmpty);
        expect(preferences.savedDirections, isEmpty);
      });

      test('notifies listeners when the spec changes', () async {
        var notifications = 0;
        controller.addListener(() => notifications++);

        await controller.select(lastOpened);

        expect(notifications, greaterThan(0));
      });

      test('does not notify when the spec stays the same', () async {
        await controller.select(lastOpened);
        var notifications = 0;
        controller.addListener(() => notifications++);

        await controller.select(lastOpened);

        expect(notifications, 0);
      });
    });

    group('every field and direction combination', () {
      test('dateAdded reaches ascending', () async {
        await controller.select(dateAdded);

        expect(controller.spec.field, dateAdded);
        expect(controller.spec.direction, SortDirection.ascending);
      });

      test('dateAdded reaches descending', () async {
        await controller.select(dateAdded);
        await controller.select(dateAdded);

        expect(controller.spec.field, dateAdded);
        expect(controller.spec.direction, SortDirection.descending);
      });

      test('title reaches ascending', () async {
        await controller.select(title);

        expect(controller.spec.field, title);
        expect(controller.spec.direction, SortDirection.ascending);
      });

      test('title reaches descending', () async {
        await controller.select(title);
        await controller.select(title);

        expect(controller.spec.field, title);
        expect(controller.spec.direction, SortDirection.descending);
      });

      test('progress reaches descending', () async {
        await controller.select(progress);

        expect(controller.spec.field, progress);
        expect(controller.spec.direction, SortDirection.descending);
      });

      test('progress reaches ascending', () async {
        await controller.select(progress);
        await controller.select(progress);

        expect(controller.spec.field, progress);
        expect(controller.spec.direction, SortDirection.ascending);
      });

      test('a locked field never leaves its default', () async {
        await controller.select(lastOpened);
        await controller.select(lastOpened);

        expect(controller.spec.field, lastOpened);
        expect(controller.spec.direction, SortDirection.descending);
      });
    });

    group('dispose', () {
      test('can be called safely', () {
        // tearDown disposes; reaching it without a throw is the assertion.
      });
    });
  });
}
