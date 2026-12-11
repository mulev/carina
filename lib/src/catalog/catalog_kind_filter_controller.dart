import 'package:flutter/foundation.dart';

import '../items/item_kind.dart';

/// The kind question's answer on one open source.
///
/// It holds an answer and notifies; the address is composed by
/// [CatalogFilterQuery] from the source's own record. The kinds themselves are
/// the app's, so carina never names one.
class CatalogKindFilterController extends ChangeNotifier {
  /// Opens on [initial], which is null for the unanswered pill every source
  /// opens with.
  CatalogKindFilterController({ItemKind? initial}) : _selected = initial;

  ItemKind? _selected;

  /// The chosen kind, or null when the pill is unanswered.
  ItemKind? get selected => _selected;

  /// Answers the kind question, or drops the answer when [kind] is null.
  /// Setting the answer it already holds notifies nothing.
  void setKind(ItemKind? kind) {
    if (identical(kind, _selected)) return;
    _selected = kind;
    notifyListeners();
  }
}
