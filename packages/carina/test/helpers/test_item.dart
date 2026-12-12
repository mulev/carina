import 'package:carina/items.dart';

/// The kind a [testItem] carries when the test does not name one.
const testItemKind = ItemKind(id: 'test-kind', displayName: 'Test kind');

/// A [CarinaItem] with no domain of its own.
///
/// Deliberately shapeless: a card or collection suite names only the field its
/// case is about and takes the rest from [testItem]. A suite that needs a
/// second *concrete* domain writes its own implementation instead — see the
/// `Book` and `Plant` pair in `test/items/carina_item_test.dart`.
class TestItem implements CarinaItem {
  /// Creates an item from resolved values. Prefer the [testItem] builder.
  const TestItem({
    required this.id,
    required this.title,
    required this.kind,
    required this.addedAt,
    this.subtitle,
    this.cover,
    this.openedAt,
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
}

/// A [TestItem] with every field defaulted, so a case names only what it
/// asserts on.
///
/// [addedAt] defaults to a fixed instant rather than `DateTime.now()`: a
/// collection sorted by recency must order the same way on every run.
TestItem testItem({
  String id = 'test-item',
  String title = 'Test item',
  String? subtitle,
  CoverSource? cover,
  ItemKind kind = testItemKind,
  DateTime? addedAt,
  DateTime? openedAt,
}) => TestItem(
  id: id,
  title: title,
  kind: kind,
  addedAt: addedAt ?? DateTime.utc(2026),
  subtitle: subtitle,
  cover: cover,
  openedAt: openedAt,
);
