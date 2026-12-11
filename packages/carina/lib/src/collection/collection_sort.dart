import 'package:flutter/widgets.dart';

/// Which way a collection's chosen sort field runs.
enum SortDirection {
  /// Smallest first: A–Z, oldest, least far along.
  ascending,

  /// Largest first: Z–A, newest, furthest along.
  descending,
}

/// What a direction shows and what reversing it resolves to.
extension SortDirectionX on SortDirection {
  /// The direction a second tap on the field already in force resolves to.
  SortDirection get toggled => this == SortDirection.ascending
      ? SortDirection.descending
      : SortDirection.ascending;

  /// The arrow the sort menu draws beside a field.
  String get glyph => this == SortDirection.ascending ? '↑' : '↓';
}

/// One sort dimension an app offers over its collection.
///
/// Carina ships no list of these: a bookshelf sorts by title and last opened,
/// a plant shelf by species and last watered, and neither is the framework's
/// to know. The app declares the list, and the app maps each [id] back to
/// whatever its own storage sorts on.
@immutable
class CollectionSortField {
  /// Declares a dimension the collection can be sorted by.
  const CollectionSortField({
    required this.id,
    required this.label,
    this.defaultDirection = SortDirection.descending,
    this.directionLocked = false,
  });

  /// Both the persistence key and the token the app's own query layer maps
  /// back to a column. Carina treats it as opaque.
  final String id;

  /// The field's wording, resolved against the ambient locale at build time.
  final String Function(BuildContext context) label;

  /// Where the field starts, and where a locked field stays.
  final SortDirection defaultDirection;

  /// Whether the field's direction is never offered.
  ///
  /// fablum's "last opened" is one: newest first is the only reading of it
  /// that means anything, so the menu shows no arrow and nothing is stored.
  final bool directionLocked;
}

/// The field a collection is sorted by, and the direction it runs in.
@immutable
class CollectionSortSpec {
  /// Sorts by [field] in [direction].
  const CollectionSortSpec(this.field, this.direction);

  /// The dimension in force.
  final CollectionSortField field;

  /// Which way [field] runs.
  final SortDirection direction;

  /// What choosing [next] resolves to.
  ///
  /// A locked field pins to its default, the field already in force toggles,
  /// and any other field takes its own default. Ported from the donor's
  /// `GeneralMenu.show`, where it was buried in a `then` callback that no
  /// test could reach without opening a menu.
  CollectionSortSpec select(CollectionSortField next) {
    if (next.directionLocked) {
      return CollectionSortSpec(next, next.defaultDirection);
    }
    if (next.id == field.id) {
      return CollectionSortSpec(next, direction.toggled);
    }
    return CollectionSortSpec(next, next.defaultDirection);
  }
}
