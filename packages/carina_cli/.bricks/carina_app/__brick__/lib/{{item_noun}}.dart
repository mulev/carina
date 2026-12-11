import 'package:carina/items.dart';

/// The kinds {{{display_name}}} declares.
///
/// Carina ships none: a reading app declares epub and pdf, a garden app
/// declares succulent and fern. Replace this one with yours.
abstract final class {{{item_label}}}Kinds {
  /// The only kind this scaffold knows about.
  static const plain = ItemKind(id: 'plain', displayName: '{{{item_label}}}');
}

/// One {{{item_noun}}} in the collection.
///
/// The seven members below are carina's contract — every collection widget
/// reads exactly these. `note` is this app's own field: anything
/// domain-specific stays here, where its type is known, and carina never sees
/// it.
class {{{item_label}}} implements CarinaItem {
  /// Creates a {{{item_noun}}}.
  const {{{item_label}}}({
    required this.id,
    required this.title,
    required this.addedAt,
    this.subtitle,
    this.cover,
    this.kind = {{{item_label}}}Kinds.plain,
    this.openedAt,
    this.note = '',
  });

  @override
  final String id;

  @override
  final String title;

  @override
  final String? subtitle;

  @override
  final CoverSource? cover;

  @override
  final ItemKind kind;

  @override
  final DateTime addedAt;

  @override
  final DateTime? openedAt;

  /// This app's own field — not part of carina's contract.
  final String note;
}
