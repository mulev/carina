import 'package:shared_preferences/shared_preferences.dart';

import 'collection_sort.dart';

/// Keeps a collection's chosen sort field, and that field's direction, in
/// shared preferences.
///
/// Holds no state of its own: every call reads or writes its own key, so two
/// instances with the same [keyPrefix] can never disagree.
///
/// The donor hard-coded one key per enum value and switched over the enum to
/// pick between them, which meant a fifth sort option needed a fifth constant.
/// Here the key is derived from the field's [CollectionSortField.id], so the
/// switch is gone and an app may declare as many dimensions as it likes.
class CollectionSortPreferences {
  /// Stores this collection's sort under [keyPrefix].
  const CollectionSortPreferences({this.keyPrefix = 'carina.collection.sort'});

  /// What every key this instance writes starts with.
  ///
  /// An app hosting two collections gives each its own prefix, so a shelf and
  /// an archive do not overwrite each other's choice.
  final String keyPrefix;

  String get _fieldKey => '$keyPrefix.field';

  String _directionKey(CollectionSortField field) =>
      '$keyPrefix.direction.${field.id}';

  /// Stores [field] as the dimension in force.
  Future<void> saveField(CollectionSortField field) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fieldKey, field.id);
  }

  /// The stored field, or the first of [fields].
  ///
  /// The fallback also catches an id that is no longer declared: an app that
  /// drops a sort dimension between releases must not start on a field that
  /// does not exist.
  Future<CollectionSortField> loadField(
    List<CollectionSortField> fields,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_fieldKey);
    return fields.firstWhere(
      (field) => field.id == stored,
      orElse: () => fields.first,
    );
  }

  /// Stores [direction] as the way [field] runs.
  ///
  /// A direction-locked field writes nothing: it has one reading, and storing
  /// the other would be storing a state the menu never offers.
  Future<void> saveDirection(
    CollectionSortField field,
    SortDirection direction,
  ) async {
    if (field.directionLocked) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_directionKey(field), direction.name);
  }

  /// The stored direction of [field], or that field's own default.
  Future<SortDirection> loadDirection(CollectionSortField field) async {
    if (field.directionLocked) return field.defaultDirection;
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_directionKey(field));
    return SortDirection.values.firstWhere(
      (direction) => direction.name == stored,
      orElse: () => field.defaultDirection,
    );
  }
}
