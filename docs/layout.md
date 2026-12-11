# Layout

One rule decides what a window gets, one function decides how a grid of tiles
is cut, and one observer keeps the platform's rotation lock honest. All of it
is geometry over a `Size` and a `TextScaler` — no device, no platform, no
widget to mount.

```dart
import 'package:carina/layout.dart';
```

| Entry point | What it does |
|---|---|
| `CarinaBreakpoints` | Every threshold the other three read, as one overridable value object |
| `AdaptiveLayout` / `AdaptiveLayoutKind` / `adaptiveLayoutFor` | Decides which of three master/detail shapes a window gets |
| `detailPaneThreshold` / `detailPaneHeightFloor` | The two numbers that decision turns on, callable on their own |
| `tileGridDelegate` / `tileColumnCount` / `tileDecodeHeight` | Grid geometry for a fixed-max-width tile grid |
| `allowedOrientationsFor` / `WindowOrientationLock` | The rotation policy, and the observer that keeps re-applying it |

## The three shapes

```dart
final layout = AdaptiveLayout.of(context);
switch (layout.kind) {
  case AdaptiveLayoutKind.single:         // one scrolling column
  case AdaptiveLayoutKind.railGrid:       // rail | grid
  case AdaptiveLayoutKind.railGridDetail: // rail | grid | detail pane
}
```

- **`single`** — the window is under `compactMaxWidth` (600 by default), or a
  large text scale has eaten so much of it that less than one tile would be
  left beside the rail. `railWidth` and `detailWidth` are 0 and `gridWidth` is
  the whole window.
- **`railGrid`** — wide enough for a rail, not wide or tall enough for a pane.
  The detail region is the app's problem: a sheet, a route, whatever suits.
- **`railGridDetail`** — wide enough and tall enough. `gridWidth` already has
  the rail, the pane and both hairlines subtracted.

The band is read off the window's *width*, never its shortest side. A 1000 x
500 window is as wide as a tablet and gets the rail; asking `shortestSide`
there would give you a phone layout on a desktop.

`AdaptiveLayout.of(context)` reads `MediaQuery.sizeOf` and
`MediaQuery.textScalerOf`, so a widget that calls it rebuilds when the window
resizes or the reader changes text size, and at no other time. A keyboard
inset does not touch it. There is nothing to mount: for a size you already
have, call `adaptiveLayoutFor(window, scaler)` directly.

## Why the width threshold is a sum

A pane needs room for everything beside it, and two of those terms grow with
the reader's text size:

```
rail + divider + detail + divider + grid padding + three tiles
300  +    1    +  380   +    1    +      32      +    482
```

| Text scale | `detailPaneThreshold` | `detailPaneHeightFloor` |
|---|---|---|
| 1.0 | 1196 | 387.75 |
| 1.5 | 1536 | 441.625 |
| 2.0 | 1876 | 495.5 |

A constant 1196 would hold a pane open at double text size in a window where
the rail alone is 600 points. The sum closes it instead, and the same window
at a larger text size steps back down a band.

The height floor exists because Android freeform hands out windows like
1280 x 360. That is wide enough for a pane by any width rule and far too short
to be one — the detail page would open with no room to start. Under the floor,
the layout keeps the rail and the grid and the app opens the detail as a
sheet.

Both numbers are public and pure. If your app wants to branch on the same
decision carina made — single-page portrait, double-page landscape — call
`adaptiveLayoutFor` or read `AdaptiveLayout.of(context).hasDetail` and branch.
Carina owns *that a window reflows at a threshold*; you own what the two
shapes render.

## Moving the thresholds

Every number lives on `CarinaBreakpoints`. Construct your own and pass it in:

```dart
const wide = CarinaBreakpoints(compactMaxWidth: 900);

final layout = adaptiveLayoutFor(window, scaler, breakpoints: wide);
// or, in a build method:
final layout = AdaptiveLayout.of(context, breakpoints: wide);
```

An app that raises `compactMaxWidth` to 900 keeps one scrolling column up to
900 points instead of 600 — an 800-point window that would have shown the rail
now shows the column. Nothing else moves: the pane threshold is still a sum of
the other fields, and the grid still cuts tiles the same way.

The two 600s are separate fields on purpose. `compactMaxWidth` asks which
layout the *window* gets and reads its width; `tabletShortestSide` asks whether
the *device* may rotate and reads the shortest side. They default to the same
number and answer different questions, so collapsing them would break the
1000 x 500 case above.

## Tile grids

```dart
GridView.builder(
  gridDelegate: tileGridDelegate(
    layout.gridWidth,
    tileExtent: (tileWidth) =>
        tileWidth / coverAspectRatio + MyCard.stripHeight(context),
  ),
  ...
)
```

`tileExtent` is handed the tile width the delegate is about to produce and
returns the cell's main-axis extent. That indirection is the whole point: a
fixed `childAspectRatio` makes the *entire* cell proportional to the tile, but
a tile's lower region — a title, a subtitle, a progress strip — does not scale
with width. One ratio fits one tile width and leaves dead space at every
other, and the card ends up absorbing the difference. Carina ships no tile, so
it cannot know your geometry; you hand it the function and it stays out of the
way.

`tileColumnCount(width)` is the same arithmetic the delegate runs, exposed for
callers that need the count before anything is laid out. It never answers
zero.

`tileDecodeHeight(devicePixelRatio, imageAspectRatio: …)` is the decode
ceiling for every image on that grid. Note what it does **not** take: the
laid-out tile width. The delegate hands out a continuously varying width — a
699-point region gives five columns of 127.0, a 1043-point region gives seven
of 135.3 — and a ceiling computed from that number keys a fresh `ResizeImage`
entry on every reflow. Rotate the device and an image already in memory is
decoded a second time, with both bitmaps resident. Deriving the ceiling from
the tile constants instead costs a little over-decoding on narrow tiles and
gives you one cache key.

## The orientation policy

```dart
await WindowOrientationLock.install();
```

Compact windows are locked to portrait; tablet-sized ones may turn any way.
`allowedOrientationsFor(size)` answers that on its own if you only want to ask.

`install()` registers a `WidgetsBindingObserver` and re-applies the lock on
every `didChangeMetrics`. It is an observer rather than a one-shot because of
a real bug: reading the window once before `runApp` left a foldable that
launched folded portrait-locked for the entire session. It had unfolded to
tablet size and nothing ever asked again.

The lock sends a platform call only when the answer actually changes.
`didChangeMetrics` also fires for keyboard insets and for every frame of a
resize drag, and the platform channel has no use for those. An app that wants
no lock at all simply never calls `install()`.

## Where `isTablet` lives

It is `CarinaBreakpoints.isTablet`, not a standalone function in
`package:carina/utils.dart`. Two reasons. It had exactly one caller in the
donor codebase, and a one-caller free function parked in a `utils` folder is a
satellite, not a utility. And its 600 is a breakpoint — as a field it moves
with the rest of them when an app overrides them, which a top-level
`const 600` never could.
