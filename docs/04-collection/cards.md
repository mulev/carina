# Item cards

Two widgets draw one item: `CarinaItemTile` for a grid cell, `CarinaItemRow`
for a full-width list row. Both come from `package:carina/collection.dart`.

They are deliberately two widgets rather than one shape-switched widget. They
share no parameters worth sharing: the tile has edit mode, a delete badge and a
progress strip over its cover; the row has download and failure state, a
summary line, category chips with per-label actions, a link-out host and a
trailing slot. A fused widget would carry both sets behind a flag — a god
object with a discriminator.

## Values, not a model

Neither widget takes an item. They take `title`, `subtitle`, `cover`, `kind`
and callbacks — plain values — and neither is generic.

```dart
CarinaItemTile(
  title: book.title,
  subtitle: book.author,
  cover: CoverSource.file(book.coverPath),
  kind: kinds.byId(book.format),
  progress: book.progress,
  progressSemanticLabel: context.l10n.percentRead(book.percent),
  onTap: () => open(book),
  onLongPress: () => showMenu(book),
)
```

The type parameter lives at the collection boundary: `CollectionView<T>` holds
the typed item and closes over it when it builds these callbacks, so a card
never needs to know what `T` is. The practical pay-off is in the tests — a card
over values is pumpable from a two-line constructor call, while a card over a
model drags a fixture into every suite that touches it.

Two parameters the cards deliberately do **not** have:

- **`isSelected`.** Multi-select is the collection's state; the collection draws
  its own scrim and check badge over whatever the card returned.
- **`cellExtent`.** An extent needs a tile width the tile does not know.
  `CarinaItemTile.coverAspectRatio` and
  `CarinaItemTile.stripHeight(context, isEditMode: ...)` are exposed instead, and
  a grid delegate composes `width / coverAspectRatio + stripHeight(...)` from
  them. Both come from the card so the two cannot drift.

## Strings are the caller's

Carina ships no ARB key for these cards. Every user-facing word is a parameter:
`deleteSemanticLabel`, `kindSemanticLabel`, `badgeSemanticLabel`,
`progressSemanticLabel`, `subtitleHint` on the tile; `cancelSemanticLabel`,
`retryTooltip`, `retrySemanticLabel`, `linkOutHost`, `trailingSemanticLabel` on
the row.

That extends to content the donor treated as chrome. An empty `title` renders an
empty line and a null `subtitle` renders an empty line — carina does not ship
the word "Unknown". A missing cover draws the card's own surface, not a book
emoji: a glyph that names a domain is content too.

Each card composes exactly one semantics node from the words it was handed, in
order, and everything beneath it is excluded. A screen reader hears
`"Dune, Frank Herbert, EPUB, Dutch, 42 per cent read"` once. The controls that
are genuinely controls — the delete badge, retry, cancel, a category chip with
an action — keep their own nodes.

## Covers

`cover` is a `CoverSource` from the `items` facet, and the two cards read it
differently because they draw different things:

| | `CarinaItemTile` → `ItemTileCover` | `CarinaItemRow` → `ItemRowCover` |
|---|---|---|
| `FileCover` | drawn, decoded at the laid-out box's pixel height | falls through to generated art |
| `AssetCover` | card surface | drawn |
| `NetworkCover` | card surface | drawn — `data:` from its own bytes, `http` through `imageCache` |
| `GeneratedCover` | card surface | art derived from `title` |
| `null` | card surface | folder glyph when `isNavigation`, else generated art |

The tile draws art the app already holds on disk; the row is the catalog
surface, so it is the one that resolves remote art.

Every "card surface" above is the tile's own backdrop — `secondaryBackground`,
the colour the cover container already carries — and
`CarinaItemTile.coverPlaceholder` is what the app draws over it: the glyph
that says "nothing here". Carina picks none: for a library it is a book, for a
comic shelf a page, and a framework that chose one would be choosing for both.

A remote cover needs bytes, and carina ships no app-wide image cache (see
[image-pipeline.md](../02-architecture/image-pipeline.md)). `CarinaItemRow` and
`ItemRowCover` therefore take a `RemoteImageCache?` and forward it to
`RemoteImage` — never `Image.network`, so a cover drawn once survives a
relaunch. Pass null and a remote cover draws the generated art instead of
fetching; a `data:` cover carries its own bytes and needs no cache, and an
icon-sized payload is dropped rather than drawn.

## Override points

The five-tier ladder, narrowest first:

1. **Theme tokens.** Both cards draw from `CarinaColorScheme`,
   `CarinaTypography`, `CarinaSpacing`, `CarinaRadii` and `CarinaShadowScheme`.
   An app that passes `CarinaThemeOverrides` restyles every card at once.
2. **Parameters.** All content, every string, and the two visual switches
   (`isCompleted`, `showsLiveDot`).
3. **`trailingWidget`.** The row's right-hand slot takes any widget and wins
   over the link-out glyph and the chevron. Its words join the row's one label
   through `trailingSemanticLabel`.
4. **Compose the leaves.** `ItemTileCover`, `ItemRowCover`, `ItemRowMetadata`,
   `ItemKindChip` and `GeneratedCoverArt` are exported, so an app that needs a
   different arrangement builds its own card out of the same parts.
5. **Write your own.** `CollectionView.buildCard` takes whatever you return.

## Kinds

`ItemKindChip` renders an `ItemKind`'s glyph in a tinted chip. Carina ships no
kind list — the registry is the app's — and the live dot is a parameter, not a
kind member: two items of the same kind differ there, which is how a streamed
and a downloaded audiobook share one glyph and are still told apart. A kind with
no `icon` draws no chip.

## Where each file came from

| fablum | carina |
|---|---|
| `design_system/components/ds_book_card.dart` | `src/collection/cards/carina_item_tile.dart` |
| `design_system/components/cards/ds_book_cover.dart` | `src/collection/cards/item_tile_cover.dart` |
| `design_system/components/cards/book_card_edit_fields.dart` | `src/collection/cards/item_tile_edit_fields.dart` |
| `design_system/components/ds_book_format.dart` | `src/collection/cards/item_kind_chip.dart` (the enum stayed behind; the kinds are the app's) |
| `design_system/components/ds_entry_card.dart` | `src/collection/cards/carina_item_row.dart` |
| `design_system/components/cards/entry_card_cover.dart` | `src/collection/cards/item_row_cover.dart` |
| `design_system/components/cards/entry_card_metadata.dart` | `src/collection/cards/item_row_metadata.dart` |
| `design_system/components/cards/generated_cover_art.dart` | `src/collection/cards/generated_cover_art.dart` |

Four of the eight donors were already domain-free and needed an import rewrite
and a vocabulary pass. The genuinely coupled ones were the tile, its cover and
its edit fields: all three read a `Book`, and all three now read parameters.
