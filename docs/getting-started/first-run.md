# Running it

```sh
cd garden_log
flutter run
```

You get a splash for a beat, then a grid with one placeholder item in it and a
plus button that adds more. That seed exists so the first run does not look
broken; deleting it is one of the first things you will do.

If `flutter run` cannot pick a target, name one:

```sh
flutter devices
flutter run -d <device-id>
```

## What is on screen, and who owns it

Carina owns the grid, the cards, the long-press menu, the app bar, the empty
state, the splash gate, the theme and the locale resolution. Your app owns what
an item *is*, where the list comes from, what opening one does, and every word
in the menu.

That split is the thing to internalise before you start editing. If you find
yourself about to add a domain word to a carina call, you are on the wrong side
of it — pass the word in instead.

## Swapping the generated item for yours

The reference app in this repo is the worked example. It is a garden, not a
bookshelf, and that is deliberate: a plant proves the item contract carries
shape rather than vocabulary.

`example/lib/plant.dart` keeps its own typed fields and derives carina's seven
contract members from them:

```dart
class Plant implements CarinaItem {
  final String nickname;
  final Species species;
  final DateTime? lastWatered;
  final DateTime? repottedAt;

  @override String get title => nickname;
  @override String? get subtitle => species.commonName;
  @override ItemKind get kind => plantKinds[species.kind]!;
  @override DateTime? get openedAt => lastWatered;
}
```

Read the last line twice. Carina's ordering field is called `openedAt` because
the first app built on it opened books; here it holds the day a plant was last
watered, and sorting by it files the garden thirstiest-first. The framework
needs no word for thirst. `repottedAt` goes one further — carina has no slot
for it at all, so it stays an app field, stored and never read.

Your own model works the same way. Keep your fields typed and yours; map the
seven members onto them.

## Declaring your kinds

Carina ships no kinds. A reading app declares epub and pdf; the garden declares
four:

```dart
const Map<PlantKind, ItemKind> plantKinds = {
  PlantKind.succulent: ItemKind(
    id: 'succulent',
    displayName: 'Succulent',
    icon: Icons.spa_outlined,
  ),
  // ...
};
```

The file fields on `ItemKind` — extensions, MIME types, magic bytes — stay
empty when your items are not files. Nothing downstream minds.

## Writing the menu

`ItemAction` is a label and a callback. Carina owns that a long press opens a
menu and what the menu looks like on each platform; the rows are yours:

```dart
List<ItemAction> actionsFor(Plant plant) => [
  ItemAction(label: 'Water', icon: Icons.water_drop_outlined,
      onInvoke: () => water(plant.id)),
  ItemAction(label: 'Repot', icon: Icons.yard_outlined,
      onInvoke: () => repot(plant.id)),
  ItemAction.delete(onInvoke: () => remove(plant.id)),
];
```

`ItemAction.delete` is the one row carina supplies, because every collection
app has it and Flutter already translates the word into every locale carina
ships. It takes a callback and nothing else — the label is not yours to pass.

## Turning a subsystem on later

Nothing stops you. Add the import, wire the registration in `main.dart`, add
the dependency the facet needs, flip the flag in `carina.yaml`, then
`carina doctor` to confirm the four agree. A facet you have not imported is not
in your binary, which is the invariant
`example/test/opt_in_cost_test.dart` measures on every release build.

## Checking your own work

The generated app carries its own runner:

```sh
./validate run phase-exit     # format, analyze, unit and widget tests
./validate run finalize       # the lot, including anything slow
```

With `--integration-tests`, the device-bound suite runs through
`scripts/run_integration_tests.sh`, which handles the asset flavor the fixture
file needs.

## Where to go next

- [`02-architecture/bootstrap.md`](../02-architecture/bootstrap.md) — the five
  tiers of the override model, in the order `runCarina` applies them.
- [`02-architecture/item-contract.md`](../02-architecture/item-contract.md) —
  the seven members, and why there are seven.
- [`04-development/cli.md`](../04-development/cli.md) — `doctor`, `generate`
  and the `carina.yaml` field reference.
