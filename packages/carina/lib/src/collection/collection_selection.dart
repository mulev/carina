import 'dart:collection';

import 'package:flutter/foundation.dart';

/// Edit mode and the item ids it has selected.
///
/// Carina tracks *which* items are picked; what gets done to them arrives as
/// an `ItemAction` the app wrote.
class CollectionSelection extends ChangeNotifier {
  final Set<String> _selected = {};
  bool _isEditing = false;

  /// Whether the collection is in edit mode.
  bool get isEditing => _isEditing;

  /// The picked ids. Unmodifiable — selection changes go through this object.
  Set<String> get selectedIds => UnmodifiableSetView(_selected);

  /// Whether nothing is picked.
  bool get isEmpty => _selected.isEmpty;

  /// How many items are picked.
  int get length => _selected.length;

  /// Whether [id] is picked.
  bool isSelected(String id) => _selected.contains(id);

  /// Enters edit mode, or leaves it and drops the selection.
  void toggleEditing() {
    _isEditing = !_isEditing;
    if (!_isEditing) {
      _selected.clear();
    }
    notifyListeners();
  }

  /// Leaves edit mode. Idempotent, so a route pop can call it blind.
  void exit() {
    if (!_isEditing && _selected.isEmpty) {
      return;
    }
    _isEditing = false;
    _selected.clear();
    notifyListeners();
  }

  /// Picks [id] if it was not picked, drops it if it was.
  void toggle(String id) {
    if (!_selected.remove(id)) {
      _selected.add(id);
    }
    notifyListeners();
  }

  /// Replaces the selection with [ids].
  void selectAll(Iterable<String> ids) {
    _selected
      ..clear()
      ..addAll(ids);
    notifyListeners();
  }

  /// Drops everything, staying in edit mode.
  void clear() {
    if (_selected.isEmpty) {
      return;
    }
    _selected.clear();
    notifyListeners();
  }

  /// Drops [id] because the item left the collection — a delete the user just
  /// invoked, or a refresh that no longer returns it.
  void forget(String id) {
    if (_selected.remove(id)) {
      notifyListeners();
    }
  }
}
