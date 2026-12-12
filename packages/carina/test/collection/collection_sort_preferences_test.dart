// Ported from fablum's
// `test/features/home/services/sort_preference_service_test.dart`, all 17
// cases. The donor's four hard-coded key names become keys derived from the
// field's own id, so the switch that picked between them is gone.
import 'package:carina/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  group('CollectionSortPreferences', () {
    const preferences = CollectionSortPreferences();

    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    tearDown(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    });

    group('saveField', () {
      test('saves the chosen field under the derived key', () async {
        await preferences.saveField(title);

        final prefs = await SharedPreferences.getInstance();

        expect(prefs.getString('carina.collection.sort.field'), 'title');
      });

      test('overwrites the previous field', () async {
        await preferences.saveField(dateAdded);
        await preferences.saveField(lastOpened);

        final prefs = await SharedPreferences.getInstance();

        expect(prefs.getString('carina.collection.sort.field'), 'lastOpened');
      });
    });

    group('loadField', () {
      test('returns the first declared field when nothing is saved', () async {
        expect(await preferences.loadField(fields), dateAdded);
      });

      test('loads the previously saved field', () async {
        await preferences.saveField(title);

        expect(await preferences.loadField(fields), title);
      });

      test('falls back to the first field for a corrupted value', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('carina.collection.sort.field', 'invalid_field');

        expect(await preferences.loadField(fields), dateAdded);
      });
    });

    group('saveDirection', () {
      test('saves the direction of the dateAdded field', () async {
        await preferences.saveDirection(dateAdded, SortDirection.ascending);

        final prefs = await SharedPreferences.getInstance();

        expect(
          prefs.getString('carina.collection.sort.direction.dateAdded'),
          'ascending',
        );
      });

      test('saves the direction of the title field', () async {
        await preferences.saveDirection(title, SortDirection.descending);

        final prefs = await SharedPreferences.getInstance();

        expect(
          prefs.getString('carina.collection.sort.direction.title'),
          'descending',
        );
      });

      test('two fields keep two different directions', () async {
        await preferences.saveDirection(dateAdded, SortDirection.ascending);
        await preferences.saveDirection(title, SortDirection.descending);

        final prefs = await SharedPreferences.getInstance();

        expect(
          prefs.getString('carina.collection.sort.direction.dateAdded'),
          'ascending',
        );
        expect(
          prefs.getString('carina.collection.sort.direction.title'),
          'descending',
        );
      });
    });

    group('loadDirection', () {
      test('returns each field default when nothing is saved', () async {
        expect(
          await preferences.loadDirection(dateAdded),
          SortDirection.descending,
        );
        expect(await preferences.loadDirection(title), SortDirection.ascending);
        expect(
          await preferences.loadDirection(lastOpened),
          SortDirection.descending,
        );
      });

      test('loads the previously saved direction', () async {
        await preferences.saveDirection(title, SortDirection.descending);

        expect(
          await preferences.loadDirection(title),
          SortDirection.descending,
        );
      });

      test('falls back to the default for a corrupted value', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'carina.collection.sort.direction.dateAdded',
          'invalid_direction',
        );

        expect(
          await preferences.loadDirection(dateAdded),
          SortDirection.descending,
        );
      });

      test('each field remembers its own direction', () async {
        await preferences.saveDirection(dateAdded, SortDirection.ascending);
        await preferences.saveDirection(title, SortDirection.descending);

        expect(
          await preferences.loadDirection(dateAdded),
          SortDirection.ascending,
        );
        expect(
          await preferences.loadDirection(title),
          SortDirection.descending,
        );
      });
    });

    group('a field beyond the first two', () {
      test('saves and loads the progress field', () async {
        await preferences.saveField(progress);

        expect(await preferences.loadField(fields), progress);
      });

      test('saves the direction of the progress field', () async {
        await preferences.saveDirection(progress, SortDirection.ascending);

        final prefs = await SharedPreferences.getInstance();

        expect(
          prefs.getString('carina.collection.sort.direction.progress'),
          'ascending',
        );
      });

      test('loads the saved direction of the progress field', () async {
        await preferences.saveDirection(progress, SortDirection.ascending);

        expect(
          await preferences.loadDirection(progress),
          SortDirection.ascending,
        );
      });

      test('returns the progress default when nothing is saved', () async {
        expect(
          await preferences.loadDirection(progress),
          SortDirection.descending,
        );
      });
    });

    group('save and load cycle', () {
      test('every declared field round-trips', () async {
        for (final field in fields) {
          await preferences.saveField(field);
          await preferences.saveDirection(field, SortDirection.ascending);

          expect(
            await preferences.loadField(fields),
            field,
            reason: 'failed for ${field.id}',
          );
          // A direction-locked field persists no direction, so it always
          // reads back its own default.
          expect(
            await preferences.loadDirection(field),
            field.directionLocked
                ? field.defaultDirection
                : SortDirection.ascending,
          );
        }
      });
    });

    // No donor: fablum hosts one collection, so its keys could be constants.
    // An app with two collections tells them apart by prefix.
    test('two prefixes do not see the stored field of the other', () async {
      const shelf = CollectionSortPreferences(keyPrefix: 'app.shelf');
      const archive = CollectionSortPreferences(keyPrefix: 'app.archive');

      await shelf.saveField(title);

      expect(await shelf.loadField(fields), title);
      expect(await archive.loadField(fields), dateAdded);
    });

    // The adoption case, measured on fablum: the app shipped
    // `library_sort_field` and a direction key per field that no prefix
    // scheme derives (`dateAdded` stored under `…_date`). A user's stored
    // sort has to survive the move onto carina.
    group('keys an app already ships', () {
      const legacy = CollectionSortPreferences(
        fieldKey: 'library_sort_field',
        directionKey: _libraryDirectionKey,
      );

      test('reads a sort stored before carina was wired in', () async {
        SharedPreferences.setMockInitialValues({
          'library_sort_field': 'title',
          'library_sort_direction_title': 'descending',
        });

        expect(await legacy.loadField(fields), title);
        expect(await legacy.loadDirection(title), SortDirection.descending);
      });

      test('keeps writing the keys the app already reads', () async {
        SharedPreferences.setMockInitialValues({});

        await legacy.saveField(dateAdded);
        await legacy.saveDirection(dateAdded, SortDirection.ascending);

        final prefs = await SharedPreferences.getInstance();

        expect(prefs.getString('library_sort_field'), 'dateAdded');
        expect(prefs.getString('library_sort_direction_date'), 'ascending');
        expect(prefs.getString('carina.collection.sort.field'), isNull);
      });
    });
  });
}

// fablum's direction keys, which no prefix scheme derives.
String _libraryDirectionKey(CollectionSortField field) => switch (field.id) {
  'dateAdded' => 'library_sort_direction_date',
  _ => 'library_sort_direction_${field.id}',
};
