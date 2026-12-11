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
  /// Stores this collection's sort under [keyPrefix], or, for an app that
  /// already ships its own storage, under the keys it already writes.
  ///
  /// [fieldKey] names the key holding the chosen field, otherwise
  /// `<keyPrefix>.field`. [directionKey] names the key holding one field's
  /// direction, otherwise `<keyPrefix>.direction.<id>`; it takes the field
  /// rather than a second prefix because a shipping app's direction keys need
  /// not be derivable from the id at all — fablum stored its `dateAdded`
  /// direction under `library_sort_direction_date`. An app adopting carina
  /// passes both, and the sort its users chose is read back after the upgrade
  /// instead of resetting once.
  ///
  /// Both stay private: a test fake or an adopter's subclass `implements`
  /// this class, and a public field would be one more member every one of
  /// them has to grow.
  const CollectionSortPreferences({
    this.keyPrefix = 'carina.collection.sort',
    String? fieldKey,
    String Function(CollectionSortField field)? directionKey,
  }) : _appFieldKey = fieldKey,
       _appDirectionKey = directionKey;

  /// What every key this instance writes starts with.
  ///
  /// An app hosting two collections gives each its own prefix, so a shelf and
  /// an archive do not overwrite each other's choice.
  final String keyPrefix;

  final String? _appFieldKey;
  final String Function(CollectionSortField field)? _appDirectionKey;

  String get _fieldKey => _appFieldKey ?? '$keyPrefix.field';

  String _directionKeyFor(CollectionSortField field) =>
      _appDirectionKey?.call(field) ?? '$keyPrefix.direction.${field.id}';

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
    await prefs.setString(_directionKeyFor(field), direction.name);
  }

  /// The stored direction of [field], or that field's own default.
  Future<SortDirection> loadDirection(CollectionSortField field) async {
    if (field.directionLocked) return field.defaultDirection;
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_directionKeyFor(field));
    return SortDirection.values.firstWhere(
      (direction) => direction.name == stored,
      orElse: () => field.defaultDirection,
    );
  }
}
