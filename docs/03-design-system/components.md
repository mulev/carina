# Components

Two groups — input and surfaces first, then feedback and overlays — all drawn
from [the theme tokens](theme-tokens.md) and none of them knowing anything
about your domain. They are exported from the facet barrel, so one import
reaches all of them:

```dart
import 'package:carina/design_system.dart';
```

Mount them under `CarinaTheme.light()` or `CarinaTheme.dark()`. Every one of
them reads `context.carinaColors`, which throws rather than falling back to
Material defaults when the theme was built without carina's extension.

The bottom edge is shared ground between toasts, docked app content and a
floating action button; [bottom-edge-contract.md](bottom-edge-contract.md)
is the page that owns that rule.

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
| Cancel label on the search field | `MaterialLocalizations.cancelButtonLabel` | `CarinaSearchField.cancelLabel` |
| Search toggle tooltip (inactive) | `MaterialLocalizations.searchFieldLabel` | `CarinaAppBar.searchTooltip` |
| Search toggle tooltip (active) | `MaterialLocalizations.closeButtonTooltip` (`Close`) | `CarinaAppBar.closeSearchTooltip`, e.g. `'Close search'` |

The reason is the dependency graph: the design system sits upstream of
`CarinaLocalizations`, so a string it needs is either the platform's or a
parameter. An app that wants its own wording passes it at the call site —
every row above has a parameter for exactly that, because the platform's word
and the app's read alike in English and differently elsewhere. Carina's own
catalog passes `CarinaLocalizations.commonCancel` into the search field for
the same reason: an app replacing carina's strings can reach that, and it
cannot reach `MaterialLocalizations`.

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
`onPressed` dims it to 50% alpha and takes it off the hit path for every
pointer, so a tap where it sits reaches whatever is painted beneath, and a
drag begun there continues on the content under the chrome. Chrome drawn over
content needs that: `InkWell` builds a `GestureDetector` that hit-tests opaque
whatever its callback, so a dimmed glyph would otherwise eat every pointer the
page was meant to get. The semantics node stays — a disabled button still
reports itself as one.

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
- `searchButtonKey` keys the search toggle on `CarinaAppBar.withSearch`, so a
  guidance spotlight anchors that one button rather than the whole bar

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
Belarusian label at 360dp) pushes the switch off the edge of the screen. The
two meet in the row's tap contract: a pointer tap hit-tests geometrically and
reaches the switch alone, so tapping the wording changes nothing, while an
assistive-technology press resolves the merged node and activates the switch
from anywhere on the row — do not wrap the row in an `InkWell` or a
`GestureDetector` to make the pointer behave like the merged node, because the
test suite pins the pointer half at tablet width.

```dart
CarinaSettingSwitchRow(
  title: 'Sync on open',
  subtitle: 'Checks the shelf each time',
  value: _sync,
  onChanged: (value) => setState(() => _sync = value),
);
```

## Feedback & overlays

Nothing in this group renders a word carina wrote. A component that needs a
label — a retry affordance, a cancel button, a FAB's accessibility name —
takes it as a parameter, because the design system sits upstream of
`CarinaLocalizations` and carina owns the affordance while the app owns its
wording.

## `CarinaToast`

A transient message anchored above the window's bottom edge, built on
`Overlay` rather than on `SnackBar` — `SnackBarBehavior.floating` lands under
an expandable FAB, because such a FAB pre-allocates its full expanded height
in the scaffold's layout.

Three entry points: `show` for an informational message, `showError` for the
same in the destructive colour and with no action, and `showIn` for the case
where the surface that started the work may be gone by the time the toast is
due — capture the `OverlayState` while that surface is alive, report into it
afterwards.

`onTap` makes the whole message a tappable underlined link; `action` renders a
separate trailing label. They are mutually exclusive, and both dismiss the
card before running their callback. `CarinaToastCard.actionKey` finds that
label in a test.

Simultaneous toasts stack upward, the first at the bottom, each later one
`CarinaSpacing.sm` above the one before.

```dart
CarinaToast.show(context, message: 'Saved', onTap: () => open(item));
CarinaToast.showError(context, message: 'Could not reach the server');
```

## `CarinaToastBody`, `CarinaToastController` and `CarinaBottomDock`

The three halves of the bottom-edge contract, spelled out in full on
[bottom-edge-contract.md](bottom-edge-contract.md). In short: wrap
`Scaffold.body` in `CarinaToastBody` and the FAB in the matching
`AnimatedPadding`, and publish the height of any docked app content to
`CarinaBottomDock.instance`.

`CarinaToastStack` and `CarinaFrameSafeNotifier` are exported because carina's
own suites drive them directly; an app has no reason to register a toast entry
by hand or to mix the notifier onto anything.

## `CarinaLoadingIndicator`

The framework's spinner at the size its caller asks for — `size`,
`strokeWidth` and an optional `color`, defaulting to 20pt, 2pt and the theme's
primary. Every indeterminate wait draws this rather than a bare
`CircularProgressIndicator`.

## `CarinaSkeletonCard`

Stands in for one grid cell while its item loads. Three cover states, resolved
in this order:

1. `failed` — a destructive frozen ring with a retry target and a corner
   dismiss.
2. a non-null `progress` with `onCancelDownload` — the spinner plus a corner
   cancel.
3. otherwise the plain spinner, determinate with a percentage once `progress`
   rises above zero.

`coverAspectRatio` is the caller's: the grid hands the placeholder the same
constant it gives the real cards beside it, which is what keeps the two from
drifting. Under the cover the card reserves
`CarinaSpacing.sm + CarinaChip.heightFor(textScaler)`, so its title and author
bars sit level with a real card's.

```dart
CarinaSkeletonCard(
  coverAspectRatio: 0.67,
  loadingLabel: l10n.loading,
  progress: job.progress,
  cancelLabel: l10n.cancel,
  onCancelDownload: job.cancel,
);
```

## `CarinaSkeletonRow`

The list-row counterpart: a grey cover box with a spinner beside three grey
bars. No parameters, no strings.

## `CarinaEmptyState`

Fills a screen that has nothing to show with a titled block of offered
actions: an optional icon, the title, an optional description, a list of
`CarinaEmptyStateAction` rows and an optional trailing text button.

Two constants carry the layout, and both are pinned by tests. The block sits
at `Alignment(0, -0.12)` rather than dead centre, leaving 44% of the safe free
space above it — the grey action card carries the visual mass and a FAB hangs
in the bottom corner, so a geometric centre reads low. The block stops growing
at 35 ems of body text, measured against the active `TextScaler` rather than
as a point constant, and centres itself in anything wider; without that cap a
tablet-sized window stretches a 44pt row across its whole width.

A row whose `onTap` is null renders dimmed and announces as a disabled button
— for an action that needs a connection while the device is offline.
`announceTitle: true` makes the title a live region, for a state that replaces
content without a tap.

```dart
CarinaEmptyState(
  icon: Icons.menu_book,
  title: l10n.emptyLibraryTitle,
  description: l10n.emptyLibraryBody,
  actions: [
    CarinaEmptyStateAction(
      icon: Icons.folder_open,
      label: l10n.addFromFiles,
      subtitle: l10n.addFromFilesSubtitle,
      onTap: _pickFile,
    ),
  ],
);
```

## `CarinaFilterMenu` and `CarinaFilterSection`

`CarinaFilterMenu.show` pushes an anchored card as a barrier-dismissible
route and returns a callback that dismisses it. A route rather than a bare
`OverlayEntry`: `Overlay.rearrange` puts every manually inserted entry back on
top after a route is pushed, so a card inserted that way outranks any dialog
opened from inside it and swallows the taps meant for it.

The card measures its own children, with a 200pt floor. A caller whose content
scrolls passes `width`, because asking a viewport for its intrinsic dimensions
is an assertion in the rendering library rather than a layout.

`CarinaFilterSection` is the collapsible row inside it. Its
`currentValueLabel` is a `String Function(BuildContext)` rather than a string,
which is what lets the summary re-read its value after the section collapses.

```dart
final dismiss = CarinaFilterMenu.show(
  context: context,
  buttonPosition: buttonRect,
  children: [
    CarinaFilterSection(
      label: 'Sort',
      currentValueLabel: (_) => sort.name,
      child: SortOptions(onPicked: (value) => setState(() => sort = value)),
    ),
  ],
);
```

## `CarinaAnchoredMenuLayout`

The placement rule the card uses, exported on its own so anything else that
hangs a surface off a button — a coach-mark tip, say — places it the same way.
A `SingleChildLayoutDelegate` rather than a `Positioned`, because where the
card's trailing edge lands is only knowable once the child has been measured,
and a delegate is what receives that measurement.

Both axes clamp. Horizontally, because a toolbar's *trailing* buttons sit at
the left edge in every right-to-left locale, where a card drawn leftwards runs
off the screen. Vertically, because a button low on the screen leaves no room
beneath it in any locale: below the button is the preference, above it the
fallback, and the clamp catches the screen that fits neither.

`clampToBounds(value, low, high)` is the clamp itself, and it is the reason
the delegate survives a range that has collapsed: a screen narrower than the
card leaves nothing to choose between, and the low bound wins.

## `CarinaFab` and `CarinaFabActionRow`

`CarinaFab.simple` is a single-action button; `CarinaFab.expandable` opens
into a column of `CarinaFabAction` rows. The unnamed constructor takes either
and asserts if given neither.

While open, the expanded form is a `TapRegion` with `consumeOutsideTaps`, so a
tap outside closes it without reaching what is underneath. Each row rides the
200ms `easeOutCubic` expansion; `CarinaFabActionRow` renders it as a label
pill beside a mini button, in one of three colour states — disabled (half
opacity, tertiary label), warning (the warning colour over a 15% tint of
itself, non-interactive), enabled.

The button does not lift itself off a toast. That stays the screen's job: wrap
it in the same `AnimatedPadding` on `CarinaToastController.instance` that
`CarinaToastBody` applies to the body.

`mainFabKey` keys the main button alone, so a guidance spotlight lights the
collapsed circle rather than the 220pt overlay the expanded form reserves, and
`CarinaFabAction.actionKey` keys one action row. `forceExpanded` shows the rows
whatever the button's own open state: a guided step presents the menu with no
user tap, and while it is true neither a tap on the main button nor one outside
can collapse it. Those taps still flip the button's own state, so clearing the
flag leaves whatever the user last chose. `CarinaFab.simple` carries no
`mainFabKey` — it renders nothing but the main button, so the widget's own
`key` already bounds it.

```dart
CarinaFab.expandable(
  semanticLabel: l10n.openActionsMenu,
  actions: [
    CarinaFabAction(
      icon: Icons.folder_open,
      label: l10n.addFromFiles,
      onPressed: _pickFile,
    ),
    if (offline) CarinaFabAction.warning(label: l10n.offline),
  ],
);
```
