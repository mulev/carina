import 'package:carina/collection.dart';
import 'package:carina/items.dart';
import 'package:flutter/material.dart';

import 'plant.dart';

/// Every plant this app holds, and the three things it can do to one.
///
/// One class, not an interface: the store is optional because the
/// subsystems-off entrypoint (`lib/main_minimal.dart`) and every widget test
/// run without a database, and "no store" is a null, not a second
/// implementation.
class Garden extends ChangeNotifier {
  /// Holds [plants], writing through to whatever [store] resolves to.
  ///
  /// A resolver rather than the store itself: the database is opened by a
  /// carina registration during boot, which is after this object exists.
  Garden(Iterable<Plant> plants, {CarinaItemStore<Plant>? Function()? store})
    : _plants = [...plants],
      _store = store;

  final List<Plant> _plants;
  final CarinaItemStore<Plant>? Function()? _store;

  CarinaItemStore<Plant>? get _db => _store?.call();

  /// The garden, in the order it was last read.
  List<Plant> get plants => List.unmodifiable(_plants);

  /// The plant with this [id], or null.
  Plant? byId(String id) {
    for (final plant in _plants) {
      if (plant.id == id) return plant;
    }
    return null;
  }

  /// The garden ordered by carina's `openedAt`, thirstiest first.
  ///
  /// Carina's ordering field is "last opened"; here that is "last watered",
  /// and the framework needs no word for either.
  List<Plant> byThirst() =>
      [..._plants]..sort((a, b) => a.openedAt!.compareTo(b.openedAt!));

  /// Fills the garden from the store, seeding it on a first run.
  ///
  /// Without a store the seed passed to the constructor is the whole garden,
  /// which is what the minimal entrypoint and the widget tests use.
  Future<void> load() async {
    final store = _db;
    if (store == null) return;
    if (await store.count() == 0) {
      for (final plant in _plants) {
        await store.add(plant);
      }
    }
    final stored = await store.all(
      sort: const ItemSort(ItemSortField.openedAt),
    );
    _plants
      ..clear()
      ..addAll(stored);
    notifyListeners();
  }

  /// The rows one plant offers on a long press. Carina owns the gesture; every
  /// word here is this app's.
  List<ItemAction> actionsFor(Plant plant) => [
    ItemAction(
      label: 'Water',
      icon: Icons.water_drop_outlined,
      onInvoke: () => water(plant.id),
    ),
    ItemAction(
      label: 'Repot',
      icon: Icons.yard_outlined,
      onInvoke: () => repot(plant.id),
    ),
    ItemAction.delete(onInvoke: () => remove(plant.id)),
  ];

  /// Records that [id] was watered just now.
  Future<void> water(String id) => _touch(
    id,
    (plant) => plant.copyWith(lastWatered: DateTime.now().toUtc()),
    {'openedAt': DateTime.now().toUtc().millisecondsSinceEpoch},
  );

  /// Records that [id] was repotted just now. `repottedAt` is an app column —
  /// carina stores it without ever reading it.
  Future<void> repot(String id) => _touch(
    id,
    (plant) => plant.copyWith(repottedAt: DateTime.now().toUtc()),
    {'repotted_at': DateTime.now().toUtc().millisecondsSinceEpoch},
  );

  /// Puts [plant] on the shelf.
  Future<void> plant(Plant plant) async {
    _plants.add(plant);
    notifyListeners();
    await _db?.add(plant);
  }

  /// Takes [id] off the shelf.
  Future<void> remove(String id) async {
    _plants.removeWhere((plant) => plant.id == id);
    notifyListeners();
    await _db?.remove(id);
  }

  Future<void> _touch(
    String id,
    Plant Function(Plant plant) change,
    Map<String, Object?> columns,
  ) async {
    final index = _plants.indexWhere((plant) => plant.id == id);
    if (index < 0) return;
    _plants[index] = change(_plants[index]);
    notifyListeners();
    await _db?.update(id, columns);
  }
}
