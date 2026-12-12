# Theme tokens

Five token sets, one `ThemeData` builder, and the hook an app uses to change
any of it without forking carina. Read this before you hard-code a colour,
a size or a corner radius anywhere in `lib/src/`.

```dart
import 'package:carina/design_system.dart';

MaterialApp(
  theme: CarinaTheme.light(),
  darkTheme: CarinaTheme.dark(),
  home: const Home(),
);
```

## The tokens

Two of the five ride on the theme as `ThemeExtension`s, so they interpolate
when the brightness changes and are read through the context. The other three
are plain constants: a spacing value has no light and dark variant.

### Colours

`CarinaColorScheme` is a palette of twelve semantic roles, not a list of
colours. `primary` is the action colour, `label` is the text colour, and
nothing is named after what it looks like. Three palettes ship: `light`,
`dark` and `sepia`.

| Role | Light | Dark |
|---|---|---|
| `primary` | `0xFF007AFF` | `0xFF0A84FF` |
| `destructive` | `0xFFFF3B30` | `0xFFFF453A` |
| `warning` | `0xFFFF9500` | `0xFFFF9F0A` |
| `systemGreen` | `0xFF34C759` | `0xFF30D158` |
| `label` | `0xFF000000` | `0xFFFFFFFF` |
| `secondaryLabel` | `0x993C3C43` | `0x99EBEBF5` |
| `tertiaryLabel` | `0x4D3C3C43` | `0x4DEBEBF5` |
| `background` | `0xFFFFFFFF` | `0xFF000000` |
| `secondaryBackground` | `0xFFF2F2F7` | `0xFF1C1C1E` |
| `tertiaryBackground` | `0xFFE5E5EA` | `0xFF1C1C1E` |
| `separator` | `0xFFC6C6C8` | `0xFF38383A` |
| `fill` | `0xFF787880` | `0xFF787880` |

`sepia` is the warm reading palette. It is a third palette, not a third
brightness: `CarinaTheme` builds light and dark, and a surface that wants sepia
reads `CarinaColorScheme.sepia` and installs it itself.

Two colours are static rather than per-palette, because they are drawn over
cover art and cover art does not follow the theme:
`CarinaColorScheme.progressBarTrack` (black at 15%) and
`CarinaColorScheme.progressBarScrim` (black at 60%).

### Typography

`CarinaTypography` is eleven `const TextStyle` values: `largeTitle` (34pt
bold), `title1` (28), `title2` (22), `title3` (20 semibold), `headline` (17
semibold), `body` (17), `callout` (16), `subheadline` (15), `footnote` (13),
`caption1` (12) and `caption2` (11). Each declares the font family, so no
style quietly falls back to a platform default.

**Carina bundles no font and depends on no font package.** Text is drawn with
whatever the platform resolves — San Francisco on iOS, Roboto on Android. A
font package would be a licence question and a download for every consuming
app, and the type scale works without one. An app that wants a different face
goes through `CarinaThemeOverrides.textTheme`, below.

`CarinaTypography.fixedLineHeightOf(style, scaler)` returns the height one line
of `style` actually renders at, with the line box pinned to
`CarinaTypography.fixedLineHeight` (1.25). Use it when a layout has to predict
a text height instead of measuring one — a grid delegate sizing a cell, say.
Do not multiply `fontSize * 1.25` yourself: the engine rounds a line box to
whole logical pixels, so the arithmetic comes out up to a pixel short and the
layout pays the difference in clipped descenders. The function measures through
a `TextPainter` and memoises by scaled size and font, because its callers sit
on the relayout path.

### Spacing

`CarinaSpacing`: `xs` 4, `sm` 8, `md` 12, `lg` 16, `xl` 20, `xxl` 24.
`minTouchTarget` is 44, the Apple HIG minimum, and anything tappable should be
at least that in both directions. `progressBar` (3) and `progressBarStrip` (6)
are the fill height and the total height of the progress strip drawn across an
item cover.

### Radii

`CarinaRadii`: `xs` 4, `sm` 8, `md` 10, `lg` 12, `xl` 16. Each has an
all-corner `BorderRadius` beside it (`xsAll` through `xlAll`), plus `mdTop` and
`mdBottom` for sheets and headers that round on one edge only.

### Shadows

`CarinaShadowScheme` carries two dual-layer sets: `card` for resting surfaces
and `elevated` for floating ones. The dark variants are stronger, because a
soft black shadow on a black background is not a shadow.

## Reading tokens in a widget

```dart
Container(
  padding: const EdgeInsets.all(CarinaSpacing.md),
  decoration: BoxDecoration(
    color: context.carinaColors.secondaryBackground,
    borderRadius: CarinaRadii.mdAll,
    boxShadow: context.carinaShadows.card,
  ),
);
```

`context.carinaColors` and `context.carinaShadows` pull their scheme off the
enclosing `ThemeData`. The names carry the package prefix on purpose: `colors`
is the most common `BuildContext` getter apps write for themselves, and two
extension members of the same name in scope are an ambiguous extension member
access at every call site. Your own `context.colors` keeps working.

When the theme was built without the extension, both throw a `StateError` that
names the missing scheme and the entry point that installs it:

```
No CarinaColorScheme in the widget tree. The enclosing ThemeData was built
without it. Wrap this widget in a MaterialApp using CarinaTheme.light() or
CarinaTheme.dark(), or add CarinaColorScheme.light to ThemeData.extensions.
```

That error is the point of the accessors. `Theme.of(context).extension<…>()`
returns null in the same situation, and a null palette turns into Material's
own default colours three frames later, somewhere else, with nothing to grep
for. Reach for the extension directly only if you genuinely want the nullable
answer.

## Overriding tokens

`CarinaThemeOverrides` is tier 2 of carina's override model: one value object
an app passes to the theme, holding whatever it wants changed.

```dart
final overrides = CarinaThemeOverrides(
  lightColors: CarinaColorScheme.light.copyWith(primary: Color(0xFF7C3AED)),
  darkColors: CarinaColorScheme.dark.copyWith(primary: Color(0xFF9F67FF)),
);

MaterialApp(
  theme: CarinaTheme.light(overrides: overrides),
  darkTheme: CarinaTheme.dark(overrides: overrides),
  home: const Home(),
);
```

Partiality comes from `copyWith`, so the app above changed its brand colour and
inherited every other role. An override it never names stays on carina's token,
and a brightness it never names stays on carina's palette entirely.

| Field | Replaces |
|---|---|
| `lightColors` / `darkColors` | the palette for that brightness |
| `lightShadows` / `darkShadows` | the shadow set for that brightness |
| `textTheme` | runs over the `TextTheme` carina built, last |

`textTheme` is a function rather than a scheme because the type tokens are
`const TextStyle` values on a static class: there is no field to override. It
receives carina's finished text theme, label colours already applied, and
returns the one to use. That is also how an app changes the font:

```dart
CarinaThemeOverrides(
  textTheme: (base) => GoogleFonts.interTextTheme(base),
);
```

Spacing and radii take no override. They are layout arithmetic that components
are built around, and an app that moves `md` from 12 to 16 does not get a
roomier design system, it gets misaligned components. Change the padding at the
call site instead.

## What CarinaTheme builds

`CarinaTheme.light()` and `.dark()` resolve the overrides, then build a
`ThemeData` whose sub-themes all read from the resolved tokens: `colorScheme`,
`scaffoldBackgroundColor`, `appBarTheme`, `dialogTheme`, `popupMenuTheme`,
`snackBarTheme`, `dividerTheme`, `progressIndicatorTheme`, and a 15-slot
`textTheme`. Both schemes also go into `ThemeData.extensions`, which is what
`context.carinaColors` and `context.carinaShadows` read.

The app bar's `systemOverlayStyle` sets the status bar, the navigation bar and
its divider all transparent, with icon brightness inverted per theme. That is
what makes Android render edge to edge. Flutter's `SystemUiOverlayStyle.light`
and `.dark` presets do not: they leave `statusBarColor` null and paint the
navigation bar opaque black.

## Testing against the theme

Widget tests mount through `pumpCarinaApp` in
[`test/helpers/carina_test_app.dart`](../../packages/carina/test/helpers/carina_test_app.dart),
which wraps the subject in a carina-themed `MaterialApp` and hands back a key
to a context below the theme:

```dart
final key = await pumpCarinaApp(tester, child: const MyWidget());
expect(Theme.of(key.currentContext!).colorScheme.primary, …);
```

It takes `brightness` and `overrides` too, so a test can mount the exact tree
an app with its own tokens would get. See
[the test harness page](../05-testing/test-harness.md) for the rest of the
helpers and for when a ported donor test keeps its own mount instead.
