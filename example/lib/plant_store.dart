import 'dart:async';

import 'package:carina/items.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'plant.dart';

CarinaItemStore<Plant>? _store;

/// The open store, or null before [openPlantStore] has run — a
/// widget test mounts the collection screen without a database behind it.
CarinaItemStore<Plant>? get plantStore => _store;

/// Opens the database behind the collection.
///
/// Registered with carina as a service, so it is live before the first frame
/// and rolled back if a later registration fails.
Future<void> openPlantStore() async {
  _store = SqfliteItemStore<Plant>(
    factory: databaseFactory,
    path: p.join(await getDatabasesPath(), 'plants.db'),
    schema: ItemSchema(
      appColumns: [
        ItemColumn('latin_name', ItemColumnType.text),
        ItemColumn('repotted_at', ItemColumnType.integer),
      ],
    ),
    codec: const PlantCodec(),
  );
}

/// Closes it again. Carina's rollback is synchronous, so the close runs
/// detached — the process is coming down either way.
void closePlantStore() {
  _store?.close().ignore();
  _store = null;
}

/// Turns a plant into a row and back.
///
/// Carina's seven contract columns plus this app's own two. The contract
/// columns carry app values — `title` is a nickname, `openedAt` is the day
/// the plant was last watered — and `repotted_at` is a field carina has no
/// slot for at all: it is stored and never read by the framework. Add a
/// column to [openPlantStore]'s schema and to both methods here together.
class PlantCodec implements ItemRowCodec<Plant> {
  /// Creates the codec.
  const PlantCodec();

  @override
  Plant fromRow(Map<String, Object?> row) => Plant(
    id: row['id']! as String,
    nickname: row['title']! as String,
    species: Species(
      commonName: (row['subtitle'] as String?) ?? '',
      latinName: (row['latin_name'] as String?) ?? '',
      kind: plantKindById((row['kind'] as String?) ?? ''),
    ),
    addedAt: DateTime.fromMillisecondsSinceEpoch(row['addedAt']! as int),
    lastWatered: _at(row['openedAt']),
    repottedAt: _at(row['repotted_at']),
  );

  @override
  Map<String, Object?> toRow(Plant item) => {
    'id': item.id,
    'title': item.title,
    'subtitle': item.subtitle,
    'cover': null,
    'kind': item.kind.id,
    'addedAt': item.addedAt.millisecondsSinceEpoch,
    'openedAt': item.openedAt?.millisecondsSinceEpoch,
    'latin_name': item.species.latinName,
    'repotted_at': item.repottedAt?.millisecondsSinceEpoch,
  };

  static DateTime? _at(Object? millis) => millis == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(millis as int, isUtc: true);
}
