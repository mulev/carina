import 'package:flutter/foundation.dart';

import 'collection_sort.dart';
import 'collection_sort_preferences.dart';

/// Holds the sort spec a collection is showing, and persists every change.
///
/// Two of the donor's couplings are gone. It asked a theme notifier whether
/// dark mode was on, because its menu carried a dark-mode switch; carina's
/// does not. And it opened the menu itself; here the app bar does that, which
/// is what makes the controller testable without a widget tree.
class CollectionSortController extends ChangeNotifier {
  /// Sorts a collection over [fields], starting on the first of them.
  CollectionSortController({
    required List<CollectionSortField> fields,
    CollectionSortPreferences preferences = const CollectionSortPreferences(),
  }) : assert(
         fields.isNotEmpty,
         'a collection declares at least one sort field',
       ),
       _fields = List.unmodifiable(fields),
       _preferences = preferences,
       _spec = CollectionSortSpec(fields.first, fields.first.defaultDirection);

  final List<CollectionSortField> _fields;
  final CollectionSortPreferences _preferences;
  CollectionSortSpec _spec;

  /// The dimensions this collection offers, in the order it offers them.
  ///
  /// Already unmodifiable: the menu reads it on every open, and wrapping it
  /// there would allocate a new view each time for a list that never changes.
  List<CollectionSortField> get fields => _fields;

  /// The field and direction in force.
  CollectionSortSpec get spec => _spec;

  /// Restores the stored spec, falling back to the first declared field.
  Future<void> load() async {
    final field = await _preferences.loadField(_fields);
    _spec = CollectionSortSpec(field, await _preferences.loadDirection(field));
    notifyListeners();
  }

  /// Resolves choosing [field] and stores the result.
  ///
  /// Returns false when the selection resolved to the spec already in force —
  /// a direction-locked field chosen twice — so a caller can skip a requery.
  Future<bool> select(CollectionSortField field) async {
    final next = _spec.select(field);
    if (next.field.id == _spec.field.id && next.direction == _spec.direction) {
      return false;
    }
    await _preferences.saveField(next.field);
    await _preferences.saveDirection(next.field, next.direction);
    _spec = next;
    notifyListeners();
    return true;
  }
}
