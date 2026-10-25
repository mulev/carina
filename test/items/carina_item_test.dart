// The contract, proved over two unrelated domains. fablum's nearest file,
// test/core/shared_book_contracts_test.dart, is a namespace smoke test that
// proves nothing about a contract, so this suite is written fresh rather than
// claimed as a port.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import '../helpers/test_item.dart';

/// A book-shaped app model: the donors' `Book`, keeping its own typed fields.
class Book implements CarinaItem {
  const Book({
    required this.rowId,
    required this.title,
    required this.kind,
    required this.addedAt,
    this.author,
    this.coverPath,
    this.filePath = '',
    this.fileHash,
    this.language,
    this.openedAt,
  });

  /// The sqlite rowid both donors key on.
  final int rowId;

  @override
  final String title;

  @override
  final ItemKind kind;

  @override
  final DateTime addedAt;

  @override
  final DateTime? openedAt;

  /// App-owned: the donors' `author` column, shown as the subtitle.
  final String? author;

  /// App-owned: the donors' `coverPath` column.
  final String? coverPath;

  /// App-owned: a book is a file, an item is not.
  final String filePath;

  /// App-owned: dedup input, consumed by the app's own import.
  final String? fileHash;

  /// App-owned: fablum has it, komiro does not.
  final String? language;

  @override
  String get id => '$rowId';

  @override
  String? get subtitle => author;

  @override
  CoverSource? get cover {
    final path = coverPath;
    return path == null ? null : CoverSource.file(path);
  }
}

/// The garden app's species record. Nothing in carina knows it exists.
class Species {
  const Species(this.commonName, this.latinName);

  /// What a gardener calls the plant.
  final String commonName;

  /// What the label on the pot says.
  final String latinName;
}

/// A plant-shaped app model: a second domain, no file anywhere in it.
class Plant implements CarinaItem {
  const Plant({
    required this.id,
    required this.species,
    required this.kind,
    required this.addedAt,
    this.photoPath,
    this.lastWatered,
    this.openedAt,
  });

  @override
  final String id;

  @override
  final ItemKind kind;

  @override
  final DateTime addedAt;

  @override
  final DateTime? openedAt;

  /// App-owned, typed, invisible to carina.
  final Species species;

  /// App-owned: the photo the gardener took.
  final String? photoPath;

  /// App-owned: the field with no contract home, and no need of one.
  final DateTime? lastWatered;

  @override
  String get title => species.commonName;

  @override
  String? get subtitle => species.latinName;

  @override
  CoverSource? get cover {
    final path = photoPath;
    return path == null ? const GeneratedCover() : CoverSource.file(path);
  }
}

/// The collection boundary: generic, so the app keeps its own type.
List<String> titlesOf<T extends CarinaItem>(List<T> items) =>
    items.map((item) => item.title).toList();

/// A leaf: no type parameter, reads the contract and nothing else.
String label(CarinaItem item) =>
    item.subtitle == null ? item.title : '${item.title} — ${item.subtitle}';

void main() {
  final hobbit = Book(
    rowId: 7,
    title: 'The Hobbit',
    kind: epubKind,
    addedAt: DateTime.utc(2026, 3, 1),
    author: 'J. R. R. Tolkien',
    coverPath: '/covers/hobbit.jpg',
    filePath: '/books/hobbit.epub',
    language: 'en',
  );
  final aloe = Plant(
    id: 'plant-3',
    species: const Species('Aloe vera', 'Aloe barbadensis'),
    kind: succulentKind,
    addedAt: DateTime.utc(2026, 4, 2),
    photoPath: '/photos/aloe.jpg',
    lastWatered: DateTime.utc(2026, 4, 20),
  );

  group('CarinaItem', () {
    test('a book-shaped model satisfies the contract with no adapter', () {
      expect(hobbit, isA<CarinaItem>());
      expect(hobbit.id, '7');
      expect(hobbit.title, 'The Hobbit');
      expect(hobbit.subtitle, 'J. R. R. Tolkien');
      expect(hobbit.cover, isA<FileCover>());
      expect(hobbit.kind.id, 'epub');
      expect(hobbit.addedAt, DateTime.utc(2026, 3, 1));
      expect(hobbit.openedAt, isNull);
    });

    test('a plant-shaped model satisfies the contract with no adapter', () {
      expect(aloe, isA<CarinaItem>());
      expect(aloe.id, 'plant-3');
      expect(aloe.title, 'Aloe vera');
      expect(aloe.subtitle, 'Aloe barbadensis');
      expect(aloe.cover, isA<FileCover>());
      expect((aloe.cover! as FileCover).path, '/photos/aloe.jpg');
      expect(aloe.kind, succulentKind);
    });

    test('the app keeps its own typed fields beside the contract', () {
      expect(hobbit.language, 'en');
      expect(hobbit.filePath, '/books/hobbit.epub');
      expect(aloe.lastWatered, DateTime.utc(2026, 4, 20));
      expect(aloe.photoPath, '/photos/aloe.jpg');
    });

    test('subtitle, cover and openedAt may all be null', () {
      final bare = testItem(id: 'bare', title: 'Bare');

      expect(bare, isA<CarinaItem>());
      expect(bare.subtitle, isNull);
      expect(bare.cover, isNull);
      expect(bare.openedAt, isNull);
      expect(label(bare), 'Bare');
    });

    test('a plant with no photo asks for generated art, not no cover', () {
      final potted = Plant(
        id: 'plant-9',
        species: const Species('Fiddle-leaf fig', 'Ficus lyrata'),
        kind: treeKind,
        addedAt: DateTime.utc(2026, 5, 4),
      );

      expect(potted.cover, const GeneratedCover());
      expect(potted.cover, isNot(isNull));
    });
  });

  group('the type parameter', () {
    test('titlesOf accepts a List<Book> and a List<Plant>', () {
      expect(titlesOf(<Book>[hobbit]), <String>['The Hobbit']);
      expect(titlesOf(<Plant>[aloe]), <String>['Aloe vera']);
      expect(titlesOf(<TestItem>[testItem()]), <String>['Test item']);
    });

    test('a leaf function takes either instance without a cast', () {
      expect(label(hobbit), 'The Hobbit — J. R. R. Tolkien');
      expect(label(aloe), 'Aloe vera — Aloe barbadensis');
    });

    test('a mixed List<CarinaItem> holds both domains', () {
      final mixed = <CarinaItem>[hobbit, aloe, testItem()];

      expect(titlesOf(mixed), <String>['The Hobbit', 'Aloe vera', 'Test item']);
    });
  });
}
