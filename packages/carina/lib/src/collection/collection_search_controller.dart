import 'dart:async';

import 'package:flutter/foundation.dart';

/// Holds a collection's search state: whether the field is open, what is in
/// it, and whether what is in it is worth running.
///
/// The donor hard-coded a 100 ms debounce and a three-character floor. Both
/// are parameters here, defaulting to the donor's values, because a collection
/// of two-letter call signs would never search at all under a floor of three.
///
/// What a query is matched against is never carina's: the controller reports
/// a string, and the app decides which of its own fields that string searches.
class CollectionSearchController extends ChangeNotifier {
  /// Debounces by [debounce] and validates against [minQueryLength].
  CollectionSearchController({
    this.debounce = const Duration(milliseconds: 100),
    this.minQueryLength = 3,
  });

  /// How long typing settles before the query is published.
  final Duration debounce;

  /// How many non-blank characters a query needs before it is worth running.
  final int minQueryLength;

  String _query = '';
  bool _isActive = false;
  Timer? _debounceTimer;

  /// The settled query. Empty until the first debounce elapses.
  String get query => _query;

  /// Whether the search field has replaced the title.
  bool get isActive => _isActive;

  /// Whether [query] is long enough to run.
  bool get hasValidQuery => _query.trim().length >= minQueryLength;

  /// Opens the search field, or closes it and clears what was typed.
  void toggle() {
    _isActive = !_isActive;
    if (!_isActive) {
      clear();
    }
    notifyListeners();
  }

  /// Takes an edit, publishing it once typing settles.
  ///
  /// [onChanged] fires after the same debounce, for a caller that wants to
  /// requery without subscribing to the controller.
  void updateQuery(String query, {VoidCallback? onChanged}) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounce, () {
      _query = query;
      notifyListeners();
      onChanged?.call();
    });
  }

  /// Empties the query and drops any edit still settling.
  void clear() {
    _query = '';
    _debounceTimer?.cancel();
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
