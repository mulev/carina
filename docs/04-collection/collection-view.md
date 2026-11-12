# Collection view

A collection is a grid or a list of items, the gestures over its cells, and the
selection those gestures build. Carina owns all three. It does not own a single
word inside the menu a long press opens.

```dart
CollectionGrid<Book>(
  items: books,
  onOpen: (book) => openReader(book),
  actions: (book) => [
    ItemAction.delete(onInvoke: () => repo.delete(book.id)),
    ItemAction.edit(onInvoke: () => openEditor(book)),
  ],
)
```

Swap `CollectionGrid` for `CollectionList` and the same props give full-width
rows instead of tiles. Nothing else changes — same selection, same menu, same
callbacks.

## Who owns what

| Carina | The app |
|---|---|
| A long press opens a context menu | Every row in it |
| The grid reflows at a breakpoint | Which items are in the collection |
| A selected cell gets a scrim and a check badge | What a delete actually deletes |
| Placeholder cells come before item cells | What a placeholder draws |

That line is the whole design. Carina ships the affordance; the app ships the
content behind it. There is no file-format list in here, no "are you sure"
dialog, and no business rule.

## `ItemAction` — a row, nothing more

An `ItemAction` is a label, an optional glyph, a destructive flag, an enabled
predicate and a callback.

```dart
ItemAction(label: 'Water', onInvoke: () => garden.water(plant))
```

Two factories exist because every collection app ships the same two rows:

- `ItemAction.delete` — destructive red, the delete glyph, and a label from
  `MaterialLocalizations.deleteButtonTooltip`. Flutter already translates that
  word everywhere, so carina ships no key for it.
- `ItemAction.edit` — carina's own `collectionActionEdit` string, because
  Flutter has no equivalent.

Both take the app's `onInvoke`. Neither carries behaviour.

### Why a row has an `id`

Multi-select composes. Two selected items each produce their *own* delete
action — two different objects, two different callbacks — and only a stable id
can say that they are the same offer:

```dart
final rows = composeSelectionActions(selectedBooks, actionsFor);
await rows.single.onInvoke(); // runs each book's own delete, in order
```

`composeSelectionActions` keeps an id only when **every** selected item offers
it and it is enabled for all of them, in the first item's order. Invoking the
composed row awaits each item's callback in turn, so a bulk delete is still the
app's delete, run N times. An app-declared row defaults its id to its label;
pass `id:` when two labels differ but mean the same offer.

A disabled row stays visible and inert rather than disappearing — the
affordance stays where the user learned it.

## Selection

`CollectionSelection` is a `ChangeNotifier` holding edit mode and a set of
item ids. Pass one in to make the collection selectable; leave it null and the
collection is read-only.

```dart
final selection = CollectionSelection();
...
CollectionGrid<Book>(items: books, selection: selection, /* ... */)
```

- `toggleEditing()` enters edit mode, and leaving drops the selection.
- `toggle`, `selectAll`, `clear` move the set; each notifies once.
- `forget(id)` drops an item that left the collection — a delete the user just
  invoked, or a refresh that no longer returns it.

In edit mode a tap selects instead of opening, and the long-press menu stands
down: both gestures cannot own the same press. The scrim and the check badge
are drawn by the collection, not the card, because which items are picked is
the collection's state. The same `CollectionSelection` survives a swap from
grid to list.

## Layout comes from the `layout` facet

`CollectionGrid` declares no tile width, no column count and no breakpoint. It
hands the width it was given to `tileGridDelegate` and composes the cell extent
from the card's own `coverAspectRatio` and `stripHeight`:

```dart
tileGridDelegate(
  constraints.maxWidth,
  tileExtent: (tileWidth) =>
      tileWidth / CarinaItemTile.coverAspectRatio +
      CarinaItemTile.stripHeight(context, isEditMode: isEditing),
)
```

The width is `constraints.maxWidth` — the box the grid was handed — not the
window. That is the shell's grid slot when the shell placed it, and the whole
window when the app did. Reading the shell's figure would be right in exactly
one of those two cases.

The tile metrics — maximum tile width, column gap, row gap — are the layout
facet's defaults, read by `tileGridDelegate`. The grid passes none of its own.
See [layout.md](../layout.md).

## Placeholders, empty state, refresh

- `placeholders` are widgets drawn *before* the items: an import in flight, a
  download, a failure awaiting retry. Carina places them first; the app draws
  them.
- `emptyState` replaces the whole collection when there are no placeholders and
  no items.
- `onRefresh` adds pull-to-refresh. Null renders no indicator.
- `firstCellKey` keys the first **item** cell so a guidance overlay can measure
  it — never a placeholder, and never a cell in edit mode. A lesson about the
  first item keeps its anchor while an import or a failed download sits at the
  head of the collection, and loses it while the long press it teaches has
  stood down. The key sits on a `KeyedSubtree` *around* the menu, never
  inside: the context menu builds its child in three tree locations at once,
  and a `GlobalKey` in there trips "Multiple widgets used the same GlobalKey".

## `ItemContextMenu` and its sheet

`ItemContextMenu` is the long press itself. The collection wraps every browse-
mode cell in one; an app rarely constructs it directly. An empty action list
renders the cell bare — an item the app offers nothing for has no menu.

`ItemContextMenu.sheet` draws the same rows without the gesture: hairline
separators in a rounded card, the shape iOS gives the real menu. A guidance
overlay teaching the long press shows that, so what the lesson shows is what
the gesture produces. The overlay's positioning is the guidance engine's
business, not the menu's.

## Writing your own presentation

`CollectionView<T extends CarinaItem>` is the shared body: it builds every
cell, routes the gestures and draws the selection. A presentation subclasses it
and answers two questions — which card a cell holds (`buildCard`) and how the
cells are laid out (`buildLayout`). That is the division Flutter makes between
`ScrollView` and its subclasses, and it is why an app can swap presentation
without the view forgetting its selection.

`buildCard` destructures the item into plain values. The `<T>` parameter lives
at this boundary and goes no deeper: a card never knows what `T` is. See
[cards.md](cards.md).
