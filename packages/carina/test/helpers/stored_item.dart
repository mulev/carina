import 'package:carina/items.dart';

import 'test_item.dart';

/// Carina's table plus the two columns the fixture app declares for itself.
///
/// `fileHash` is indexed because the donor indexes its own duplicate-detection
/// column (`database_helper.dart:64`), and an index is the thing the rejected
/// side-table strategy could not have carried.
ItemSchema storedItemSchema() => ItemSchema(
  appColumns: [
    ItemColumn('author', ItemColumnType.text),
    ItemColumn('fileHash', ItemColumnType.text, indexed: true),
  ],
);

/// A [CarinaItem] carrying app columns carina never names.
///
/// Composes [TestItem] rather than restating it: the seven contract fields
/// stay the shared fixture's, and the two typed app fields are what a store
/// suite needs to prove the column-extension strategy.
class StoredItem implements CarinaItem {
  /// Wraps [contract] and adds the fixture app's own two fields.
  const StoredItem(this.contract, {this.author, this.fileHash});

  /// The seven fields carina reads.
  final TestItem contract;

  /// The app's own author column.
  final String? author;

  /// The app's own duplicate-detection column.
  final String? fileHash;

  @override
  String get id => contract.id;

  @override
  String get title => contract.title;

  @override
  String? get subtitle => contract.subtitle;

  @override
  CoverSource? get cover => contract.cover;

  @override
  ItemKind get kind => contract.kind;

  @override
  DateTime get addedAt => contract.addedAt;

  @override
  DateTime? get openedAt => contract.openedAt;

  /// Two items are the same when they store as the same row.
  ///
  /// [CoverSource] and [ItemKind] are value types without their own `==`, so
  /// both are compared through the form this fixture persists them in — which
  /// is the only form a round-trip can preserve.
  @override
  bool operator ==(Object other) =>
      other is StoredItem &&
      other.id == id &&
      other.title == title &&
      other.subtitle == subtitle &&
      encodeCover(other.cover) == encodeCover(cover) &&
      other.kind.id == kind.id &&
      other.addedAt == addedAt &&
      other.openedAt == openedAt &&
      other.author == author &&
      other.fileHash == fileHash;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    subtitle,
    encodeCover(cover),
    kind.id,
    addedAt,
    openedAt,
    author,
    fileHash,
  );

  @override
  String toString() => 'StoredItem($id, $title, author: $author)';
}

/// A [StoredItem] with every field defaulted, so a case names only what it
/// asserts on.
StoredItem storedItem({
  String id = 'test-item',
  String title = 'Test item',
  String? subtitle,
  CoverSource? cover,
  ItemKind kind = testItemKind,
  DateTime? addedAt,
  DateTime? openedAt,
  String? author,
  String? fileHash,
}) => StoredItem(
  testItem(
    id: id,
    title: title,
    subtitle: subtitle,
    cover: cover,
    kind: kind,
    addedAt: addedAt,
    openedAt: openedAt,
  ),
  author: author,
  fileHash: fileHash,
);

/// The TEXT the fixture app stores a [CoverSource] as.
///
/// Carina persists whatever this returns without reading it — which is what
/// keeps `CoverSource`'s variants out of the schema.
String? encodeCover(CoverSource? cover) => switch (cover) {
  null => null,
  FileCover(:final path) => 'file:$path',
  AssetCover(:final path) => 'asset:$path',
  NetworkCover(:final url) => 'network:$url',
  GeneratedCover() => 'generated:',
};

/// Reads back what [encodeCover] wrote.
CoverSource? decodeCover(String? value) {
  if (value == null) return null;
  final separator = value.indexOf(':');
  final payload = value.substring(separator + 1);
  return switch (value.substring(0, separator)) {
    'file' => CoverSource.file(payload),
    'asset' => CoverSource.asset(payload),
    'network' => CoverSource.network(payload),
    _ => const CoverSource.generated(),
  };
}

/// Maps a [StoredItem] onto carina's row and back.
class StoredItemCodec implements ItemRowCodec<StoredItem> {
  /// Resolves the stored `kind` id through the app's own [kinds].
  const StoredItemCodec(this.kinds);

  /// The kinds the fixture app declares.
  final ItemKindRegistry kinds;

  @override
  Map<String, Object?> toRow(StoredItem item) => {
    'id': item.id,
    'title': item.title,
    'subtitle': item.subtitle,
    'cover': encodeCover(item.cover),
    'kind': item.kind.id,
    'addedAt': item.addedAt.millisecondsSinceEpoch,
    'openedAt': item.openedAt?.millisecondsSinceEpoch,
    'author': item.author,
    'fileHash': item.fileHash,
  };

  @override
  StoredItem fromRow(Map<String, Object?> row) => StoredItem(
    TestItem(
      id: row['id']! as String,
      title: row['title']! as String,
      subtitle: row['subtitle'] as String?,
      cover: decodeCover(row['cover'] as String?),
      kind: kinds.byId(row['kind']! as String) ?? testItemKind,
      addedAt: DateTime.fromMillisecondsSinceEpoch(
        row['addedAt']! as int,
        isUtc: true,
      ),
      openedAt: switch (row['openedAt']) {
        final int stamp => DateTime.fromMillisecondsSinceEpoch(
          stamp,
          isUtc: true,
        ),
        _ => null,
      },
    ),
    author: row['author'] as String?,
    fileHash: row['fileHash'] as String?,
  );
}
