import 'package:carina/items.dart';
import 'package:flutter/material.dart';

/// The shapes a plant comes in, as Carina Garden sees them.
///
/// Carina ships no kinds: a reading app declares epub and pdf, this one
/// declares succulent and fern. The enum is the app's, and so is every word
/// in it.
enum PlantKind {
  /// Thick-leaved, drought-tolerant.
  succulent,

  /// Shade, damp soil, no direct sun.
  fern,

  /// Woody, slow, and eventually too big for the window.
  tree,

  /// Grown to be picked.
  herb,
}

/// What a plant is, botanically — the app's own type, invisible to carina.
@immutable
class Species {
  /// Names a species.
  const Species({
    required this.commonName,
    required this.latinName,
    required this.kind,
  });

  /// What the owner calls the species: "Aloe", "Boston fern".
  final String commonName;

  /// What the label at the nursery said.
  final String latinName;

  /// Which shape this species grows in.
  final PlantKind kind;
}

/// One plant on the shelf.
///
/// The seven contract members below are carina's, and every one of them is
/// derived from a field this app chose: `title` is a nickname, `subtitle` is a
/// species, and `openedAt` — carina's "last opened" — is the day the plant was
/// last watered. Carina sorts a garden by thirst without knowing the word.
@immutable
class Plant implements CarinaItem {
  /// Plants one.
  const Plant({
    required this.id,
    required this.nickname,
    required this.species,
    required this.addedAt,
    this.lastWatered,
    this.repottedAt,
    this.photo,
  });

  /// What the owner calls this particular plant.
  final String nickname;

  /// The species it belongs to.
  final Species species;

  /// When it was last watered, or null if it never has been.
  final DateTime? lastWatered;

  /// When it was last repotted. Carina has no slot for this one at all — it
  /// is an app field, and it stays here.
  final DateTime? repottedAt;

  /// The photo on the tile, or null for generated art.
  final CoverSource? photo;

  @override
  final String id;

  @override
  final DateTime addedAt;

  @override
  String get title => nickname;

  @override
  String? get subtitle => species.commonName;

  @override
  CoverSource? get cover => photo;

  @override
  ItemKind get kind => plantKinds[species.kind]!;

  @override
  DateTime? get openedAt => lastWatered;

  /// This plant with [lastWatered] or [repottedAt] moved forward.
  Plant copyWith({DateTime? lastWatered, DateTime? repottedAt}) => Plant(
    id: id,
    nickname: nickname,
    species: species,
    addedAt: addedAt,
    lastWatered: lastWatered ?? this.lastWatered,
    repottedAt: repottedAt ?? this.repottedAt,
    photo: photo,
  );
}

/// The kinds this app declares, one per [PlantKind].
///
/// Carina ships no list and no glyphs for one: the ids are persisted by this
/// app, the labels are this app's copy, and the file fields stay empty because
/// a plant is not a file.
const Map<PlantKind, ItemKind> plantKinds = {
  PlantKind.succulent: ItemKind(
    id: 'succulent',
    displayName: 'Succulent',
    icon: Icons.spa_outlined,
  ),
  PlantKind.fern: ItemKind(
    id: 'fern',
    displayName: 'Fern',
    icon: Icons.grass_outlined,
  ),
  PlantKind.tree: ItemKind(
    id: 'tree',
    displayName: 'Tree',
    icon: Icons.park_outlined,
  ),
  PlantKind.herb: ItemKind(
    id: 'herb',
    displayName: 'Herb',
    icon: Icons.eco_outlined,
  ),
};

/// The [PlantKind] whose [ItemKind] carries [id], for reading a stored row
/// back. Falls back to [PlantKind.herb] for a row written by a later version
/// that declared a kind this build has never heard of.
PlantKind plantKindById(String id) => plantKinds.entries
    .firstWhere(
      (entry) => entry.value.id == id,
      orElse: () =>
          const MapEntry(PlantKind.herb, ItemKind(id: '', displayName: '')),
    )
    .key;

DateTime _day(int month, int day) => DateTime.utc(2026, month, day);

/// Eight plants — enough to fill the grid at every breakpoint carina's layout
/// facet defines, and enough that an ordering assertion means something.
final List<Plant> sampleGarden = [
  Plant(
    id: 'aloe',
    nickname: 'Aloe',
    species: const Species(
      commonName: 'Aloe vera',
      latinName: 'Aloe barbadensis',
      kind: PlantKind.succulent,
    ),
    addedAt: _day(1, 6),
    lastWatered: _day(9, 2),
  ),
  Plant(
    id: 'bertha',
    nickname: 'Bertha',
    species: const Species(
      commonName: 'Boston fern',
      latinName: 'Nephrolepis exaltata',
      kind: PlantKind.fern,
    ),
    addedAt: _day(2, 14),
    lastWatered: _day(10, 19),
  ),
  Plant(
    id: 'clive',
    nickname: 'Clive',
    species: const Species(
      commonName: 'Jade plant',
      latinName: 'Crassula ovata',
      kind: PlantKind.succulent,
    ),
    addedAt: _day(3, 1),
    lastWatered: _day(10, 11),
  ),
  Plant(
    id: 'dill',
    nickname: 'Dill',
    species: const Species(
      commonName: 'Dill',
      latinName: 'Anethum graveolens',
      kind: PlantKind.herb,
    ),
    addedAt: _day(4, 22),
    lastWatered: _day(10, 23),
  ),
  Plant(
    id: 'ficus',
    nickname: 'Ficus',
    species: const Species(
      commonName: 'Fiddle-leaf fig',
      latinName: 'Ficus lyrata',
      kind: PlantKind.tree,
    ),
    addedAt: _day(5, 9),
    lastWatered: _day(10, 6),
  ),
  Plant(
    id: 'gregory',
    nickname: 'Gregory',
    species: const Species(
      commonName: 'Rosemary',
      latinName: 'Salvia rosmarinus',
      kind: PlantKind.herb,
    ),
    addedAt: _day(6, 30),
    lastWatered: _day(10, 15),
  ),
  Plant(
    id: 'hugo',
    nickname: 'Hugo',
    species: const Species(
      commonName: 'Maidenhair fern',
      latinName: 'Adiantum raddianum',
      kind: PlantKind.fern,
    ),
    addedAt: _day(7, 18),
    lastWatered: _day(10, 21),
  ),
  Plant(
    id: 'olive',
    nickname: 'Olive',
    species: const Species(
      commonName: 'Olive tree',
      latinName: 'Olea europaea',
      kind: PlantKind.tree,
    ),
    addedAt: _day(8, 3),
    lastWatered: _day(9, 27),
  ),
];
