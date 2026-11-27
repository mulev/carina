# Viewer

The chrome around one open item: a top bar with the title and the way out, a
bottom bar with the position and the controls, the fade and auto-hide between
them, and a thumbnail dock for items made of units. What is actually on screen
under that chrome is yours.

```dart
ViewerScaffold(
  title: course.title,
  navigator: LessonNavigator(course),      // yours
  renderer: (context, reportTap) => LessonView(course),  // yours
  onClose: () => Navigator.of(context).pop(),
  slots: ViewerSlots(
    settingsSheet: (context, controller) => LessonSettings(controller),
  ),
);
```

Carina never opens a file, decodes a format or links a rendering engine. That
is a licensing boundary, not a preference: flureadium, the engine fablum reads
with, is LGPL-3.0, and Dart links statically, so an LGPL node anywhere in
carina's graph would propagate copyleft to every app that depends on the
framework. `test/package/no_flureadium_import_test.dart` fails the suite if the
name appears anywhere under `lib/`.

## The contract

`ViewerNavigator` is the whole conversation between the chrome and the
content. Implement it over whatever you render.

| Member | What the chrome does with it |
|---|---|
| `position` / `positions` | draws the progress bar, the percentage and the section label |
| `isAtStart` / `isAtEnd` | disables the step buttons instead of guessing from `position` |
| `hasSections` | renders the two section buttons, or leaves them out entirely |
| `goToNext` / `goToPrevious` | the two chevrons |
| `goToPreviousSection` / `goToNextSection` | the two skip buttons, never called when `hasSections` is false |
| `goToUnit` | a tap on a dock thumbnail, always clamped to `0..unitCount - 1` first |
| `resumeToken` / `restore` | nothing — they exist for the store below |

`positions` must be a broadcast stream: the chrome listens, and so does
whatever else you wire to it.

A worked implementation over a plain `PageView`:

```dart
class SlideNavigator implements ViewerNavigator {
  SlideNavigator(this.controller, this.slideCount);

  final PageController controller;
  final int slideCount;
  final _positions = StreamController<ViewerPosition>.broadcast();

  int _index = 0;

  @override
  ViewerPosition? get position => _at(_index);

  @override
  Stream<ViewerPosition> get positions => _positions.stream;

  @override
  bool get isAtStart => _index == 0;

  @override
  bool get isAtEnd => _index == slideCount - 1;

  @override
  bool get hasSections => false;

  @override
  Future<void> goToNext() => goToUnit(_index + 1);

  @override
  Future<void> goToPrevious() => goToUnit(_index - 1);

  @override
  Future<void> goToUnit(int unitIndex) async {
    _index = unitIndex;
    await controller.animateToPage(
      unitIndex,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
    _positions.add(_at(_index));
  }

  // A deck has no sections, so these never run.
  @override
  Future<void> goToNextSection() async {}

  @override
  Future<void> goToPreviousSection() async {}

  @override
  String? get resumeToken => '$_index';

  @override
  Future<void> restore(String token) => goToUnit(int.parse(token));

  ViewerPosition _at(int index) => ViewerPosition(
    progress: slideCount <= 1 ? 0 : index / (slideCount - 1),
    unitIndex: index,
    unitCount: slideCount,
  );
}
```

`sectionLabel` is rendered verbatim. Carina never parses it and never resolves
it for you — if your format has a table of contents, resolving the current
entry out of it is your code's job, and the result comes back as a string.

### Position, and where it is kept

`resumeToken` is the same opaque string
[progress tracking](progress-tracking.md) stores. The navigator produces it,
`ItemProgressStore` writes it down, `restore` takes it back. Nothing in this
facet looks inside it, so there is one progress model rather than two:

```dart
final tracker = ItemProgressTracker(
  itemId: item.id,
  store: store,
  probe: () async => ItemProgress(
    fraction: navigator.position?.progress ?? 0,
    resumeToken: navigator.resumeToken,
  ),
);
```

The tracker asks on its own cadence; the navigator answers from wherever it
happens to be. Suspend the tracker (`isSuspended`) around a jump, as you would
anywhere else.

## The slots

Affordances are carina's, content is the app's. Carina owns that there is a
settings button and that it opens a sheet; what is in the sheet is yours. An
unfilled slot has no button at all — nothing renders a control that would open
an empty surface.

| Slot | Affordance | Shape |
|---|---|---|
| `topBarActions` | your own buttons, between the title and the settings button | `List<Widget> Function(BuildContext)` |
| `settingsSheet` | the settings button, opening a modal sheet | `(context, scrollController) => Widget` |
| `contentsSheet` | the contents button, opening a draggable sheet at 0.6, between 0.3 and 0.9 | `(context, scrollController) => Widget` |
| `pageDock` | the contents button, opening a dock over the content instead | `(context, dismiss) => Widget` |
| `transportRow` | replaces the bottom bar's navigation row while it returns non-null | `Widget? Function(BuildContext)` |

Both sheet builders receive the `ScrollController` from `CarinaBottomSheet`.
Pass it into whatever scrolls inside, or dragging the sheet and scrolling its
list will fight each other.

`transportRow` is the seam read-aloud controls occupy in both donor apps.
Carina ships no transport controls of its own: media chrome is out of scope for
the framework, and the row you return is rendered as given.

### Dock or sheet

Fill `pageDock` when a unit is something you can show a picture of — a comic
page, a photo, a slide. Fill `contentsSheet` when the item has named entries —
chapters, lessons, tracks. Fill both and the dock wins: a paged item picks the
dock, and the sheet builder is never called. The donor branched on a format
string here; carina branches on which slot you filled.

`PageDock` takes the thumbnails you already have and a stream of the ones you
are still making:

```dart
pageDock: (context, dismiss) => PageDock(
  unitCount: 40,
  currentUnitIndex: navigator.position?.unitIndex ?? 0,
  initialThumbnails: cache.ready(item.id),
  thumbnails: cache.events(item.id),   // Stream<PageThumbnail>
  onUnitSelected: (index) {
    navigator.goToUnit(index);
    dismiss();
  },
  onDismiss: dismiss,
),
```

Carina never produces a thumbnail. Decoding an archive, rasterising a page and
writing the file are all yours; the dock reads paths.

Each event you push is a `PageThumbnail`:

```dart
controller.add(PageThumbnail(unitIndex: index, path: file.path));
```

The strip magnifies under the finger the way the macOS dock does, and the lens
is the part worth not touching. Two properties the suite pins:
`pageDockLensTransforms` materialises only a ~3σ window, so a 5,000-unit item
costs the same per frame as a 40-unit one; and `pageDockVisualIndexAt` inverts
the *rendered* geometry rather than the rest grid, which is the only reason a
tap on a pushed thumbnail resolves to that thumbnail instead of its neighbour.

While it is open the dock publishes its height through `CarinaBottomDock`, so
a toast raised over it clears it — see the
[bottom-edge contract](../03-design-system/bottom-edge-contract.md).

## The renderer handshake

`renderer` is called with a `reportTap` callback:

```dart
typedef ViewerRendererBuilder =
    Widget Function(BuildContext context, ViewerTapReporter reportTap);
```

A pure-Flutter renderer can ignore it. The scaffold's surface sits under the
bars, so Flutter's own hit test already decides who gets a tap.

A platform-view renderer cannot. The native view consumes touches outside
Flutter's hit test, which means a tap on a bar reaches the renderer too. Report
the taps your renderer did not use, in surface-local coordinates, and carina
re-runs the real hit test against the live render view before it acts:

```dart
renderer: (context, reportTap) => EngineView(
  onUnhandledTap: (localPosition) => reportTap(localPosition),
),
```

Because the filter runs the actual hit test, the answer follows whatever is
painted: the bars while they are up, nothing while they are faded out. No
geometry is restated anywhere, so a bar that changes height cannot drift out of
sync with the rule.

The bottom bar owns only the controls that can act. Its background and its
progress readout are painted but never on the hit path, and a control with a
null callback leaves it too, so a tap on a dimmed `chevron_left` or on the gap
between two glyphs toggles the chrome exactly as a tap on the page does.
Without that, the bar is a rectangle that silently eats every tap inside it.
None of that is tap-only: the background is out of the hit test for every
pointer, so a drag begun on it continues on the content beneath — a scroll or
a page turn that starts over the bar belongs to the page. The bar has nothing
a drag could mean, and a gesture it claimed only to drop would be worse than
one it never took.

The top bar is the other way round, deliberately. Its background hit-tests
opaque, so a tap beside the title is the top bar's and toggles nothing. The
fall-through above is not free — a tap that misses a glyph hides the chrome
and resets no auto-hide — and the three donor cases that bought it (RD-14,
RD-22, RD-37) were all filed against the bottom bar's readout and its disabled
chevrons. The title block under the status bar bought none of them, and fablum
records the same split in `docs/04-development/constraints.md`.

A tap the content owns toggles the chrome. The bars stay up for five seconds
after the last interaction, and any control resets that countdown. Holds keep
them up for as long as something needs them:

```dart
controller.addHold(#transport);     // read-aloud is playing
controller.removeHold(#transport);
```

Each holder uses its own token. fablum once carried a single flag with two
writers, and a read-aloud availability check finishing while a tip note stood
released the note's hold, hid the bars under the card and spent a tip nobody
answered. A set of tokens makes that impossible: only the holder that took one
can release it.

## What carina deliberately does not ship

Every row below exists in the donor apps and stays there. Where the chrome
needs the capability, the replacement is named.

| Donor | What binds it | Replacement |
|---|---|---|
| `base_reader_screen.dart`'s `Flureadium readium` field | the engine handle itself | none — the app owns the engine |
| `publication`, `currentLocator`, `Link`, `readingOrder`, `metadata.title`, `locations.totalProgression` | flureadium types | `ViewerPosition` and `ViewerScaffold.title` |
| `reader_locator_handler.dart` | consumes flureadium's locator stream | `ViewerNavigator.positions` |
| `reader_navigation_controller.dart` and its readium/pdf/image subclasses | all import flureadium | `goToNext` / `goToPrevious` / `goToUnit` / the two section moves |
| `reader_progress_controller.dart`, the readium and pdf progress adapters and converters | flureadium locator ⇄ app progress | `resumeToken` / `restore`, persisted by `ItemProgressStore` |
| `table_of_contents_sheet.dart` | renders `Publication.tableOfContents` as nested `Link`s | `ViewerSlots.contentsSheet` |
| `reader_settings_sheet.dart`, `pdf_settings_sheet.dart`, `widgets/settings/*` | flureadium preference types, per format | `ViewerSlots.settingsSheet` |
| `bar/reader_tts_controls.dart` and the ten TTS hooks on the screen | flureadium's `PlaybackSession` | `ViewerSlots.transportRow` and `ViewerSlots.topBarActions` |
| `completion_dialog.dart`, `PostReadingNudge`, `markBookAsCompleted` | a book-domain rule and the app's repository | `ViewerScaffold.onClose` — closing means what you decide |
| `cbz_thumbnail_service.dart` and its pipeline, worker and isolate pool | decode archive entries into thumbnails | `PageDock` takes paths and a stream |
| `TipHost`, `AppTips`, `ReaderTipProgress` | the guidance engine | the guidance facet; `ViewerChromeController.addHold` is the seam a note uses |

Two komiro-only pieces stay in komiro for a different reason — one consumer,
not a licence: the long-press scrub controller with its preview bubble, and the
chapter ticks on the dock hairline, which need a chapter-marker service that
reads the publication.

## Localization

Nine keys, all prefixed `viewer`: the close, settings and contents tooltips,
the four navigation tooltips, the percentage readout and the dock's
screen-reader label. The percentage is a key rather than `'$n%'` in Dart
because the sign moves — Turkish writes `%42`, French `42 %` — and the dock
label is a sentence, not a template to assemble.

The navigation tooltips say "page" in English because that is the word a
reader expects. The API calls them units so a photo viewer can relabel them;
override `CarinaLocalizations` if your app needs different wording.
