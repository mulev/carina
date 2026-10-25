# Components — input & surfaces

Nine widgets, all drawn from [the theme tokens](theme-tokens.md) and none of
them knowing anything about your domain. They are exported from the facet
barrel, so one import reaches all of them:

```dart
import 'package:carina/design_system.dart';
```

Mount them under `CarinaTheme.light()` or `CarinaTheme.dark()`. Every one of
them reads `context.colors`, which throws rather than falling back to Material
defaults when the theme was built without carina's extension.

## Naming

Every symbol carries the `Carina` prefix, and that is not decoration: a file
importing both `package:flutter/material.dart` and this facet would hit an
ambiguous import on `Chip`, `AppBar`, `Dialog` and `BottomSheet` without it.
`test/design_system/input_surfaces_integration_test.dart` imports both with no
prefix and no `show` clause; it compiling is the proof.

## Localized chrome

`CarinaSearchField` and `CarinaAppBar` are the only two components that render
text the caller did not hand them. They take it from Flutter's own
`MaterialLocalizations` — the delegate `MaterialApp` installs anyway and
`TextField` already requires as an ancestor — never from carina's own strings.

| What | Comes from | Override |
|---|---|---|
| Search placeholder | `MaterialLocalizations.searchFieldLabel` | `CarinaSearchField.hint`, `CarinaAppBar.searchHint` |
| Cancel label on the search field | `MaterialLocalizations.cancelButtonLabel` | none — it is the platform's word for the platform's control |
| Search toggle tooltip (inactive) | `MaterialLocalizations.searchFieldLabel` | none |
| Search toggle tooltip (active) | `MaterialLocalizations.closeButtonTooltip` (`Close`) | `CarinaAppBar.closeSearchTooltip`, e.g. `'Close search'` |

The reason is the dependency graph: the design system sits upstream of
`CarinaLocalizations`, so a string it needs is either the platform's or a
parameter. An app that wants its own wording passes it at the call site.

## `CarinaButton`

Four variants, one loading state, an optional leading glyph. Minimum height is
`CarinaSpacing.minTouchTarget`.

- `CarinaButton(...)` with `variant:` — `CarinaButtonVariant.primary`,
  `.secondary`, `.text`, `.destructive`
- `CarinaButton.primary` — filled, white on `colors.primary`
- `CarinaButton.secondary` — outlined, primary on transparent
- `CarinaButton.text` — plain text
- `CarinaButton.destructive` — plain text in `colors.destructive`

`isLoading: true` swaps the label for a spinner and disables the button; a null
`onPressed` disables it without the spinner.

```dart
CarinaButton.primary(label: 'Save', onPressed: _save, icon: Icons.check);
```

## `CarinaIconButton`

A glyph inside a 44pt square, whatever `size` the glyph itself is. A null
`onPressed` dims it to 50% alpha.

`tooltip` does double duty: it is the `Tooltip` message and the semantics
label. Leave it null when a parent `Semantics` node already names the control —
the glyph is wrapped in `ExcludeSemantics`, so a null tooltip means the button
says nothing of its own.

```dart
CarinaIconButton(icon: Icons.close, tooltip: 'Close', onPressed: _close);
```

## `CarinaTextField`

Borderless single- or multi-line input with an optional error line below it in
`colors.destructive`. `enabled: false` dims the whole field to 50%. `style` and
`hintStyle` override body type; everything else (`keyboardType`,
`textInputAction`, `obscureText`, `maxLines`, `autocorrect`) forwards to the
underlying `TextField`.

```dart
CarinaTextField(
  hintText: 'Paste a link',
  errorText: _error,
  onSubmitted: _download,
);
```

## `CarinaSearchField`

A borderless query field whose cancel control slides in over 200ms while the
field holds focus, clears the controller, then fires `onCancel`.

- `CarinaSearchField(...)` — with the cancel control
- `CarinaSearchField.compact(...)` — without it, for use inside a bar

`hint` defaults to the platform's search label. Pass a `controller` to read or
clear the query from outside.

```dart
CarinaSearchField(onChanged: _filter, onCancel: _clear);
```

## `CarinaAppBar`

One widget, three constructors, one toolbar of height in all of them.

- `CarinaAppBar(...)` — standard: `title` over `subtitle`, or `titleWidget` in
  preference to both; forwards `leading`, `leadingWidth`, `actions`,
  `centerTitle` and `automaticallyImplyLeading` to the Material `AppBar`
- `CarinaAppBar.withSearch(...)` — search: the toggle flips between
  `Icons.search` and `Icons.close`, and `CarinaSearchField.compact` replaces
  the title only while `isSearchActive`. `searchHint` and `closeSearchTooltip`
  are the override seam described above
- `CarinaAppBar.action(...)` — action: `leadingAction`, optional
  `centerWidget` and `trailingAction`, spread with `spaceBetween`

```dart
Scaffold(
  appBar: CarinaAppBar.withSearch(
    isSearchActive: _searching,
    onSearchToggle: () => setState(() => _searching = !_searching),
    onSearchChanged: _filter,
    closeSearchTooltip: 'Close search',
  ),
);
```

## `CarinaDialog`

A modal alert: centred title, a content slot, and an action row laid out
`CarinaDialogActionsLayout.horizontal` (default) or `.stacked`. An empty
`actions` list renders no action area at all.

`CarinaDialog.show<T>` pushes it and completes with whatever an action pops.

```dart
final confirmed = await CarinaDialog.show<bool>(
  context: context,
  title: 'Remove item',
  content: const Text('This cannot be undone.'),
  barrierDismissible: false,
  actions: [
    CarinaButton.text(label: 'Cancel', onPressed: () => Navigator.pop(context, false)),
    CarinaButton.destructive(label: 'Remove', onPressed: () => Navigator.pop(context, true)),
  ],
);
```

## `CarinaBottomSheet`

Sheet chrome: handle bar, a header row at least 44pt high (`title` or
`titleWidget`, plus optional `trailing`), the scrollable `content`, and an
optional sticky `footer` above the safe area. The surface is a `Material`, so a
`ListTile` dropped straight into `content` paints correctly.

`CarinaBottomSheet.show<T>` presents it through `DraggableScrollableSheet` at
60% of the screen, draggable between 40% and 85%. Its builder hands you the
`ScrollController` your scrollable inside the sheet must use.

```dart
CarinaBottomSheet.show<void>(
  context: context,
  builder: (scrollController) => CarinaBottomSheet(
    title: 'Sort by',
    content: ListView(controller: scrollController, children: options),
  ),
);
```

## `CarinaChip`

A compact pill carrying a label, an icon, or both — it asserts if you give it
neither. Three variants: `coverOverlay` (filled primary, white bold, legible
over artwork), `tintedPrimary` and `neutral`.

`liveDot: true` overlays a green dot on the icon and requires one.

`CarinaChip.heightFor(TextScaler)` is the pill's height at a given scale.
Callers reserving space for a chip before layout — skeletons, item cards — use
it instead of copying the padding arithmetic.

```dart
const CarinaChip(label: 'EN', icon: Icons.menu_book);
SizedBox(height: CarinaChip.heightFor(MediaQuery.textScalerOf(context)));
```

## `CarinaSettingSwitchRow`

One settings row: a two-line label beside an adaptive switch. A null
`onChanged` disables the row and greys the title.

Two details are load-bearing, both pinned by tests. `MergeSemantics` makes the
row announce as a single node — without it a screen reader landing on the
switch says "switch, off" with nothing naming it. The label column is
`Expanded` — without the flex, a long translation (measured: a 36-rune
Belarusian label at 360dp) pushes the switch off the edge of the screen.

```dart
CarinaSettingSwitchRow(
  title: 'Sync on open',
  subtitle: 'Checks the shelf each time',
  value: _sync,
  onChanged: (value) => setState(() => _sync = value),
);
```
