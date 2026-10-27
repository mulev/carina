# Collection chrome

The chrome is everything around the grid: the app bar, the sort menu behind it,
the filter chips above it, the add button in the corner. Carina ships all four.
It ships no sort field, no filter value and no search field, because a sort
field is a column and carina has never seen your database.

The whole facet turns on one rule. **Carina ships the mechanism, the app
declares the dimensions.**

## The three dimensions

| Dimension | What the app declares | What carina does with it |
|---|---|---|
| Sort | `CollectionSortField`s, each with an `id` and a label | Draws them in a menu, resolves what a tap means, persists the choice |
| Filter | A `CollectionFilterDimension<V>` over its own type | Draws a chip row or a picker sheet, reports the pick |
| Search | Nothing but the widget | Debounces the typing and says whether the query is long enough to run |

None of the three touches storage. Carina hands back a field id, a value and a
string; the query that uses them is yours.

## Sort

A sort field is a label and an opaque `id`:

```dart
final sortFields = <CollectionSortField>[
  CollectionSortField(id: 'dateAdded', label: (c) => c.l10n.sortDateAdded),
  CollectionSortField(
    id: 'title',
    label: (c) => c.l10n.sortTitle,
    defaultDirection: SortDirection.ascending,
  ),
  CollectionSortField(
    id: 'lastOpened',
    label: (c) => c.l10n.sortLastOpened,
    directionLocked: true,
  ),
  CollectionSortField(id: 'progress', label: (c) => c.l10n.sortProgress),
];
```

`directionLocked` is for a field with only one sensible reading. "Last opened"
is always newest first, so the menu draws no arrow beside it and nothing is
stored for it.

`CollectionSortController` holds the current `CollectionSortSpec` and writes
every change to `shared_preferences`. `select()` returns false when the
selection resolved to the spec already in force, so you can skip the requery:

```dart
onSortSelected: (field) async {
  if (await sort.select(field)) await _reload();
},
```

### Mapping an id to your own storage

The `id` is a token carina passes through untouched. You map it:

```dart
String orderBy(CollectionSortSpec spec) {
  final dir = spec.direction == SortDirection.ascending ? 'ASC' : 'DESC';
  return switch (spec.field.id) {
    'title' => 'title COLLATE NOCASE $dir',
    'progress' => 'totalProgression $dir',
    'lastOpened' => 'lastOpened DESC',
    _ => 'dateAdded $dir',
  };
}
```

A collation, a Firestore field path, an in-memory comparator — carina does not
care which, and will never generate one for you. The donor's enum carried its
own SQL. That is exactly the part that could not be extracted.

### Two collections in one app

`CollectionSortPreferences` derives its keys from `keyPrefix` and the field's
`id`, so an app with a shelf and an archive gives each its own prefix and they
stop overwriting each other:

```dart
CollectionSortController(
  fields: archiveFields,
  preferences: const CollectionSortPreferences(keyPrefix: 'app.archive'),
);
```

### Keys an app already ships

An app that stored its sort long before it adopted carina points the store at
the keys it already writes, and nothing resets at upgrade:

```dart
CollectionSortPreferences(
  fieldKey: 'library_sort_field',
  directionKey: (field) => switch (field.id) {
    'dateAdded' => 'library_sort_direction_date',
    _ => 'library_sort_direction_${field.id}',
  },
);
```

`directionKey` takes the field rather than a second prefix because a shipping
app's keys need not be derivable from the id at all — fablum stored its
`dateAdded` direction under `library_sort_direction_date`. Both are optional:
left unset, the keys come from `keyPrefix` as before.

## Filter

One dimension declaration feeds both filter affordances:

```dart
final genres = CollectionFilterDimension<BookGenre>(
  id: 'genre',
  values: controller.availableGenres,  // SELECT DISTINCT, app-side
  valueLabel: (c, g) => g.displayName(c.l10n),
  selected: controller.selected,
  onSelected: (g) { controller.select(g); _reload(); },
);
```

`CollectionFilterChips` renders it as a scrolling chip row above the grid. The
chip that clears the filter is centred with the rest until the row first
overflows, then pins itself to the leading edge so it stays reachable. Values
are sorted by their rendered label, which keeps the row alphabetical in
whichever language the labels came back in.

An empty `values` list renders nothing at all. The common case is a collection
with nothing in it yet, and a row of one chip reading "All" is noise.

`CollectionFilterSheet` renders the same dimension as a multi-select sheet for
assigning values to a single item. Its title and confirm wording are yours:
this sheet says "Assign genre" and "Done" in one product and something else in
the next.

```dart
CarinaBottomSheet.show(
  context: context,
  builder: (controller) => CollectionFilterSheet<BookGenre>(
    scrollController: controller,
    dimension: genres,
    title: context.l10n.genrePickerTitle,
    confirmLabel: context.l10n.commonDone,
    initialSelection: book.genres.toSet(),
    onConfirmed: (picked) => repository.setGenres(book.id, picked),
  ),
);
```

## Search

`CollectionSearchController` debounces typing and tells you whether the query
is worth running. It never decides what a query matches:

```dart
Future<List<Book>> _query() => search.hasValidQuery
    ? repository.searchBooks(            // title OR author — your choice
        search.query,
        orderBy: orderBy(sort.spec),
        genreFilter: genre.selected,
      )
    : repository.getAllBooks(
        orderBy: orderBy(sort.spec),
        genreFilter: genre.selected,
      );
```

The defaults are the donor's: 100 ms debounce, three characters. Both are
constructor arguments, because a collection of two-letter call signs would
never search at all under a floor of three.

## Putting it together

```dart
Scaffold(
  appBar: CollectionAppBar(
    search: search,
    sort: sort,
    searchHint: context.l10n.librarySearchHintTitleAuthor,
    onSortSelected: (field) async {
      if (await sort.select(field)) await _reload();
    },
    selectionMode: edit.isEditMode,
    selectionLeading: CarinaButton.destructive(
      label: context.l10n.homeDeleteAllAction,
      onPressed: _handleDeleteAll,
    ),
    selectionTrailing: CarinaButton.text(
      label: context.l10n.commonDone,
      onPressed: _toggleDeleteMode,
    ),
  ),
  body: Column(
    children: [
      CollectionFilterChips<BookGenre>(dimension: genres),
      Expanded(child: CollectionGrid<Book>(items: books, ...)),
    ],
  ),
  floatingActionButton: CollectionFab(
    onlineStream: connectivity.connectivityStream,
    initialIsOnline: connectivity.isOnline,
    actions: [
      CollectionAddAction(
        icon: Icons.folder_open,
        label: context.l10n.fabAddFromFiles,
        subtitle: context.l10n.emptyShelfFilesSubtitle,
        onInvoke: _handleAddBook,
      ),
      CollectionAddAction(
        icon: Icons.link,
        label: context.l10n.fabDownloadFromUrl,
        subtitle: context.l10n.emptyShelfUrlSubtitle,
        onInvoke: _showUrlDownloadDialog,
        requiresNetwork: true,
      ),
    ],
  ),
);
```

`CollectionAppBar` listens to both controllers itself, so the bar redraws
without you wiring anything. The body does not: listen to the controllers
where your query lives and rebuild from there.

Two things about the FAB. `requiresNetwork` is the only field carina reads: a
row marked with it goes inert while the stream says offline, and a warning row
appears under the rest. And the FAB lifts itself above the live toast stack,
which the design system's own `CarinaFab` deliberately does not do. See
[the bottom-edge contract](../03-design-system/bottom-edge-contract.md) for why
that lift belongs to the screen's wrapper, which is what `CollectionFab` is.

## The five strings carina owns

Everything else the chrome renders is handed to it. These five are carina's,
and they are in all 51 locales:

| Key | English | Where it renders |
|---|---|---|
| `collectionSearchHint` | Search | the search field, when the app names no fields of its own |
| `collectionSortTooltip` | Sort | the sort button's tooltip |
| `collectionFilterAll` | All | the chip that clears a filter, when the dimension declares no `allLabel` |
| `collectionFabOpenActions` | Open add options | the add button's screen-reader label |
| `collectionOfflineMode` | Offline mode | the warning row appended while offline |

An app that wants its own wording passes it: `searchHint` on the bar,
`allLabel` on the dimension, `title` and `confirmLabel` on the sheet.

## What stayed in the app

The donor's home feature was 26 files. Ten of them had something generic in
them; the other sixteen were fablum through and through.

| Donor file | What came across |
|---|---|
| `models/sort_option.dart` | `CollectionSortField` and `CollectionSortSpec`. The `sqlOrderBy` extension stayed: it names columns. |
| `services/sort_preference_service.dart` | `CollectionSortPreferences`, with keys derived from `field.id` instead of four constants and a switch. |
| `controllers/library_sort_controller.dart` | `CollectionSortController`, minus the theme-mode lookup and the menu it used to open itself. |
| `controllers/library_search_controller.dart` | `CollectionSearchController`, with the debounce and the floor as arguments. |
| `widgets/library_app_bar.dart` | `CollectionAppBar`. The selection mode's two buttons became slots. |
| `widgets/general_menu.dart` | The sort section only. The dark-mode switch, premium row and help row are app content. |
| `widgets/library_fab.dart` | `CollectionFab`. |
| `widgets/library_add_actions.dart` | The shape, as `CollectionAddAction`. The three book-import rows stayed. |
| `widgets/library_genre_chips.dart` | The layout, as `CollectionFilterChips<V>`. `BookGenre` stayed. |
| `widgets/genre_picker_sheet.dart` | The layout, as `CollectionFilterSheet<V>`. The 22-genre list and the `uncategorized` exclusion stayed. |

The sixteen that stayed whole are the shelf's own orchestration, its
repositories, its grid handlers and its dialogs. A framework that took those
would be fablum with a different name on it.

## Related

- [Collection view](collection-view.md) — the grid and list the chrome wraps.
- [Cards](cards.md) — what a cell draws.
- [Bottom-edge contract](../03-design-system/bottom-edge-contract.md) — why the
  FAB lifts itself and `CarinaFab` does not.
