# Guidance

Teaching a user how an app works: one engine that decides *when* to teach, and
renderers that decide *how*.

```dart
final engine = GuidanceEngine(
  ledger: GuidanceLedger(),
  tracker: tracker,
  catalog: [                                   // yours
    GuidanceLesson(
      id: 'lesson_reader_chapters',            // never renamed
      surface: Surfaces.reader,                // yours
      tier: GuidanceTier.earned,
      copy: (context) => context.l10n.readerChaptersTip,   // your ARB
      teaches: const GuidanceFeature('reader_toc'),
      trigger: (context, progress) => progress.counter('chapters_read') >= 3,
    ),
  ],
  earnedBudget: 4,                             // your number
);
```

Carina ships no lesson, no surface, no feature and no sentence. It cannot: a
framework that names one has already decided what the app is about. What it
ships is the affordance — a lesson fires once, it costs a budget, and
something more important always wins.

## Carina owns when; the app owns what

The split is the whole design. Carina decides whether a lesson may be taught
right now and remembers that it was; the app decides which lessons exist, what
they say, and what counts as having earned one. No business rule crosses that
line, which is why nothing here knows what a chapter, a shelf or a car head
unit is.

Four things an app declares, and carina never does:

| The app declares | Carina does with it |
|---|---|
| `GuidanceSurface` | Counts the lessons each one has spent |
| `GuidanceLesson` | Picks the first one its surface allows |
| `GuidanceFeature` | Disqualifies the lesson that teaches it |
| `GuidanceInhibitor` | Refuses to teach while it is active |

## Surfaces

A surface is one place an app may teach, with the budget it will ever spend
there. Declare them as constants:

```dart
abstract final class Surfaces {
  static const reader = GuidanceSurface('reader', earnedCap: 2);
  static const player = GuidanceSurface('audio_player', unconditionalCap: 1);
  static const collection = GuidanceSurface('collection', earnedCap: 1);

  /// A projected car screen: a note there says "look away from the road".
  static const car = GuidanceSurface('car');
}
```

The id is the stored name — the ledger's keys and the `[Guidance]` log carry
it, and two surfaces are equal when their ids are, so tuning a cap between
releases does not strand the rows already in a user's store.

A surface with both caps at zero is **muted**: the engine refuses it by name
(`surface_muted`) rather than by cap, so a prohibition reads as one in the log
instead of looking like an exhausted budget. A surface that budgets one tier
and not the other refuses the unbudgeted tier as `surface_cap` — which is how
a reading page stays free of lessons nobody earned.

## Tiers and the two budgets

`GuidanceTier.unconditional` fires the first time its surface opens;
`GuidanceTier.earned` fires only once the user's behaviour asks for it. Each
surface caps each tier separately, and every earned lesson in the app also
shares one lifetime `earnedBudget`.

`earnedBudget` is required rather than defaulted: it is one per thing the app
thinks is worth learning, and a budget below the app's earned-lesson count is
an entry that can never fire. Carina has no opinion on the number.

## Lessons

```dart
GuidanceLesson(
  id: 'lesson_collection_long_press',
  surface: Surfaces.collection,
  tier: GuidanceTier.earned,
  copy: (context) => context.l10n.collectionLongPressTip,
  teaches: const GuidanceFeature('collection_context_menu'),
  trigger: (context, progress) => progress.counter('item_count') >= 5,
)
```

- **`id`** is the ledger key. Renaming it re-teaches every user who already
  learned the lesson.
- **`copy`** resolves from a `BuildContext` at render time, so a language
  change mid-session cannot leave a lesson speaking the previous locale. It
  comes from the app's own ARB — carina's localizations carry chrome, never
  content, because a lesson's sentence may name a title the user typed.
- **`teaches`** is the control the lesson exists to point at. Using it
  disqualifies the lesson silently: a user who found the control on their own
  is not refusing the lesson, they made it unnecessary. One field rather than
  a clause per trigger, because a rule written out four times is a rule three
  of them can be missing.
- **`trigger`** takes the live situation and the stored counters separately,
  because they come from different places: the call site knows the first, the
  engine reads the second.

## Progress: `increment` is behaviour, `set` is state

`GuidanceProgressTracker` persists counters under app-chosen names, and the
two writers are not interchangeable:

```dart
await tracker.increment('chapters_read');          // behaviour
await tracker.set('item_count', collection.length); // state
await tracker.recordFeatureUsed(const GuidanceFeature('reader_toc'));
```

A re-arm clears every counter written with `increment` and every used feature,
and keeps every counter written with `set`. That asymmetry is load-bearing:
clearing the shelf's size would report an empty collection and permanently
disqualify the lesson that waits for a full one, which is the opposite of what
a re-arm is for.

`recordFeatureUsed` also publishes on `tracker.featureUsed`, which is how a
presentation standing on screen closes the moment the user does the thing it
was explaining — a notifier rather than a poll, because that exit has to
answer in the same turn.

## Inhibitors: what beats a lesson

Carina knows of nothing more important than a lesson, by name. An app that
plays audio says so:

```dart
class AudioInhibitor implements GuidanceInhibitor {
  @override
  String get reason => 'audio_playing';        // what the log prints

  @override
  bool get isActive => player.isPlaying;       // read at decision time

  @override
  Listenable? get changes => player;           // says when that answer moves
}
```

App-wide reasons go to `GuidanceEngine.inhibitors`. A reason bound to one
screen — a text-to-speech controller disposed with its route — goes to that
screen's `GuidanceContext.inhibitors` instead, so nothing captures a
controller that will outlive it. Both lists are read, engine first.

`changes` is what makes a refusal temporary. A refusal is the only thing
between a lesson and the screen, and nothing else can see it lapse: the
engine reads `isActive` while answering an ask it did not start, so a lesson
refused because audio was playing stays unoffered for the rest of the launch
unless some counter happens to move afterwards. A reason that can stop
returns itself here; a reason that never moves returns `null`, and
`GuidanceHost` then binds nothing — `Listenable.merge` ignores nulls, so an
app with no changing inhibitor pays one allocation that never fires.

The host binds the merge of `GuidanceEngine.inhibitors`' signals for the life
of one engine and asks again **only on the edge to "none active"**. A playing
session ticks on every position update and says nothing new; an ask per tick
would be a store round-trip and a forced frame per tick on every mounted
host, for as long as audio runs. The re-ask goes through the same path a
moved counter takes, so a presentation already standing keeps its place.

`GuidanceContext.inhibitors` is not bound: a context inhibitor is owned by
the screen that built it and arrives rebuilt on every ask, so binding it
would re-register per build. The engine still consults it on every ask.

## The suppression matrix

`GuidanceEngine.candidateFor` walks the catalog for the surface, skips every
lesson whose feature is already used or whose trigger says no, and then asks
one question of the lesson whose turn it is:

| Refusal | Means |
|---|---|
| `retired_by_migration` | Something before carina already taught it |
| `already_shown` | This build taught it |
| `surface_muted` | The surface may never teach |
| `surface_cap` | The surface has spent its budget for that tier |
| *the inhibitor's own reason* | Something more important is happening |
| `global_cap` | The app's lifetime earned budget is spent |

The order is not alphabetical. A closed row refuses first, whatever the live
situation would say. A muted surface leads the live checks, ahead of the
matrix order, because its budget is zero and a later `surface_cap` would mask
a prohibition that exists for an entirely different reason.

Asking does not consume: `candidateFor` is pure, and the caller confirms with
`markShown` once the lesson is actually on screen.

## The ledger, offers and re-arming

`GuidanceLedger` keeps three facts apart, because conflating them breaks the
earned budget: *offered* (it reached the screen), *shown* (it was taught) and
*retired* (something else taught it, and it costs nothing).

An offer is not the lesson. A presentation the user never read must be
offerable again, so `markShown` only counts the offer — `offerCap` (default 2)
is how many offers one lesson gets before it is spent however it ended. Carina
needs that cap: the engine answers with the first fresh lesson in catalog
order, so without it an always-dismissed lesson would be that answer forever
and would starve the ones behind it.

An offer row proves a measured frame, not a resolved anchor. The host writes
it one frame after the presentation mounts, and only when the box the
presenter painted measures non-empty inside the window — so a presentation
that mounted and painted nothing leaves the ledger untouched and the lesson
is still offerable.

```dart
await engine.showGuidanceAgain();
```

That clears both stores and fires `engine.rearmed`, so a screen already up
re-asks instead of waiting for the next launch. Anything recorded while the
run is still erasing is refused and reported as refused — `markShown` returns
`false` — because a row the re-arm is about to withdraw would leave the user
with a lesson that is neither on screen nor offerable again.

An app upgrading from an onboarding flow of its own retires what that flow
already taught:

```dart
await ledger.markRetired('lesson_reader_chapters');
```

Retiring rather than marking shown is what stops a migration spending an
upgrader's earned budget. Carina carries no migration of its own: the flags
belong to the app that wrote them, so the seeding is a migration registered
with `CarinaRegistry`'s runner.

## The host

`GuidanceHost` binds one surface to the engine and hands whatever it is given
to a presenter:

```dart
Stack(
  children: [
    const MyScreenBody(),
    GuidanceHost(
      engine: engine,
      surface: Surfaces.reader,
      presenter: myPresenter,
      anchorFor: (lesson) => anchors[lesson.id],
      reofferOn: chaptersRead,          // a Listenable that ticks
      obstructions: MediaQuery.viewPaddingOf(context),
    ),
  ],
)
```

It asks once, on mount, records the offer one frame later — and only when the
box its presenter painted measures non-empty inside the window — and banks
the lesson itself on either banking exit: the user closing it on purpose, or
using the control it points at while it stands. A presentation that reached
no visible box is logged on the `Guidance` channel and taken down with
nothing written, so the lesson survives for the next ask and neither banking
exit can spend it. Everything it draws comes from the presenter; the rest of
its box stays transparent to hit testing, so a lesson explains a screen
without taking it over.

Three things are worth getting right at the call site:

- **`reofferOn`.** The host asks once. Without a tick, a lesson earned
  mid-session waits for the next open of this screen.
- **`anchorVisible`.** While a presentation stands and this turns false, the
  user has put the surface away themselves, which is the lesson landing rather
  than an interruption, so it banks and comes down. Pass the same notifier to
  `reofferOn`: with nothing standing the host refuses to ask at all while this
  is false, and schedules no retry of its own.
- **`obstructions`.** Pass the system insets and nothing else. The host takes
  the larger of that and `CarinaBottomDock` on the bottom edge — never their
  sum, because the dock's height is measured from the window's bottom and
  already spans any inset the docked surface paints through. See
  [the bottom-edge contract](../03-design-system/bottom-edge-contract.md).

### What a host is mounted against

**Everything a presenter is handed is in the host's own box.** Both claims
above are declared against the window's edges, so the host reduces each by
however much of it falls outside its box, and resolves the target relative to
that box as well. A host that owns the window converts by zero, which is why
the rule went unstated for as long as every host did.

That reduction is measured on every frame a presentation is built in, never
taken once when it goes up: a sheet dragged to full height or a route sliding
in moves the host's box without firing a window metric, and the host rebuilds
the frame after it finds the box somewhere new.

So the one thing a call site has to get right is that the host's box **is**
the area the lesson may use: mount it at the root of the `Stack` that spans
the surface, not inside a `SafeArea` and not inside a child that covers part
of it. A host whose box is not the window — one in a bottom sheet, a pane, a
dialog — is a supported mount, and a sheet still sliding in is the case that
forces the rule: box-relative geometry is the only kind that does not move
while the surface carrying it does. Docked content *below* the box needs no
`obstructions` entry at all, because the box already ends above it; content
that overlays the box is what `CarinaBottomDock` is for.

What is still measured against the window is whether the card reached it.
A lesson whose card lands off-window — an empty box, or a box no part of
which overlaps the window — is logged on the `Guidance` channel, writes
nothing, and stays available for the next ask. That is the whole penalty: no
offer row, no shown row, and neither banking exit can spend it.

## Presenters

How a lesson is drawn is a separate decision from whether it may be taught,
and the seam between them is one interface:

```dart
abstract interface class GuidancePresenter {
  Widget build(BuildContext context, GuidancePresentation presentation);
}
```

A `GuidancePresentation` carries the lesson, the target's rect in the host's
own box, the obstructions measured against that box, the painted-box key and
the two exits — and nothing else. A renderer cannot reach the engine, the
ledger, or another lesson, which is what keeps "one engine, two renderers"
true rather than aspirational.

`paintedKey` is the host's handle on the box the renderer actually paints. The
host allocates one per lesson it shows and hands it over; a renderer attaches
it to the card, the backdrop — whatever the user would have seen — and never
to a full-window wrapper.

## The two renderers carina ships

One is quiet and one is loud, and the difference is not decoration: it is how
much of the screen the lesson is allowed to take.

| | `InlineNotePresenter` | `SpotlightPresenter` |
|---|---|---|
| Draws | One card beside the control | A dimmed screen with a hole in it |
| Taps elsewhere | Reach the screen underneath | Are swallowed by the backdrop |
| Covers | One control | A sequence of them |
| Ends when | The user dismisses it | The sequence runs out, or the user leaves |
| Good for | A control the user nearly found | A first open, where nothing is familiar yet |

```dart
GuidanceHost(
  engine: engine,
  surface: Surfaces.collection,
  presenter: const InlineNotePresenter(),
  anchorFor: (lesson) => anchors[lesson.id],
)
```

That is the whole of the note. It takes the target rect, the sentence and the
obstructions the host measured, anchors a card to whichever edge of the target
has more room, and keeps a caret pointing at the target even after a screen
edge has pushed the card off centre. The card is opaque and the dismiss action
is a real button of 44pt, both of which the form it replaced could not manage:
drawing 13pt italic text over a cover measured 1.00:1 against the artwork
underneath.

The spotlight is the same seam with more of the screen:

```dart
SpotlightPresenter(
  stepsFor: (lesson) => switch (lesson.id) {
    'lesson_collection_tour' => [
      SpotlightStep(
        targetKey: filterKey,
        annotationText: context.l10n.tourFilters,   // your ARB
        arrowDirection: SpotlightArrowDirection.up,
      ),
      SpotlightStep(
        targetKey: sortKey,
        annotationText: context.l10n.tourSort,
        arrowDirection: SpotlightArrowDirection.up,
        spotlightShape: SpotlightShape.roundedRect,
      ),
    ],
    _ => const [],
  },
  analytics: observability.analytics,
)
```

`stepsFor` is the app's, and it has to be: carina knows a sequence has steps,
not what they point at. The engine still decides whether the lesson runs at
all, which is the point of putting a tour behind a presenter rather than
calling it from a screen's `initState` — a tour that has already been walked
does not run again, and one the user is too busy for does not interrupt them.

Reaching the end of the sequence is the completed exit. Leaving it through
Skip is the dismiss exit. Both spend the lesson, and the ledger keeps the same
row for either, because what differs is the user's mood and not what they now
know.

### What a step can say

`SpotlightStep` carries the geometry of one moment. The fields that decide
what a step looks like:

- **`spotlightShape`** is a circle by default, sized by `spotlightRadius`. For
  anything that is not round — a row, a card, a text field — use
  `SpotlightShape.roundedRect`, which reads the target's own bounds and pads
  them.
- **`annotationPosition`** defaults to `auto`, which puts the sentence under
  the target when there is room and above it when there is not. The `left` and
  `right` overrides anchor it beside the target instead, which is what a wide
  screen wants.
- **`secondaryTargetKey`** lights a second control alongside the first. Two
  holes, one sentence.
- **`customContent`** is a widget drawn over the backdrop and under the
  sentence. It is the slot for a gesture demonstration — a hand swiping a page
  — which is the kind of thing a framework has no business shipping and an app
  has every reason to own.
- **`onActivated`** fires when the step takes the screen. Use it to open
  whatever the step is about to point at, so the hole lands on a control that
  is actually visible.

The geometry itself is a pure function, `SpotlightLayout.of`, over a screen
size and two rects. That is not an implementation detail so much as the reason
the maths is trustworthy: every placement rule on this page is asserted
directly in `spotlight_layout_test.dart`, with no widget pumped.

### Accessibility, which is not optional here

A spotlight dims the screen and eats taps, so getting this wrong locks someone
out of their own app. Three rules hold:

- Each of the three controls is a button with a name — `Next`, `Back` and
  whatever word you pass as `skipLabel` — in a box of at least one touch
  target. komiro's originals were bare icons with no semantics at all, which a
  screen reader announced as nothing.
- The back affordance on the first step is invisible, inert **and** excluded
  from the semantics tree, so a reader does not offer a control that does
  nothing.
- Each step's sentence is announced as one live region when the step arrives.
  The note does the same, for the same reason: a reader should hear a sentence
  rather than its fragments.

## Writing a third

Implement the interface. The presentation is everything a renderer gets, and
that is deliberate:

```dart
class CoachMarkPresenter implements GuidancePresenter {
  const CoachMarkPresenter();

  @override
  Widget build(BuildContext context, GuidancePresentation presentation) =>
      MyCoachMark(
        key: presentation.paintedKey,
        rect: presentation.target,
        text: presentation.lesson.copy(context),
        safeArea: presentation.obstructions,
        onClose: presentation.onDismiss,
      );
}
```

Three obligations, and no others. Resolve the copy inside `build`, against the
context you were handed, so a language change mid-session takes effect. Call
exactly one exit, exactly once: `onDismiss` when the user closes it,
`onCompleted` when they do the thing it was explaining. And attach
`presentation.paintedKey` to the box you paint — a presenter that attaches it
to a full-window wrapper reports every lesson as seen. Everything else — what
it looks like, how it animates, whether it has a backdrop — is yours.

A presenter holds no state. It is rebuilt on every frame of the host's build,
so anything that needs to persist belongs in the widget it returns.

## The five ways out

Carina's override model, as it applies here. Each tier is cheaper than the one
below it:

| Tier | What it changes | How |
|---|---|---|
| 1. Tune | Budgets, the offer cap, what counts as earned | `GuidanceEngine`'s constructor and your own triggers |
| 2. Restyle | The face of a sentence, the word for leaving | `annotationStyle` and `skipLabel` on `GuidanceSpotlight`, or the presenter that holds them |
| 3. Swap the renderer | How every lesson on one surface is drawn | `GuidanceHost.presenter` — carina's two, or a different one per surface |
| 4. Write a renderer | All of it, keeping the engine | `implements GuidancePresenter` |
| 5. Omit the facet | Everything | Never import `package:carina/guidance.dart` |

Tier 2 is where the font question lands. Carina takes no font dependency, so
`annotationStyle` defaults to `CarinaTypography.title3` in white and an app
that wants a handwritten face passes one in. komiro's tours used Caveat; that
stays in komiro, where the dependency belongs.

## Coming from an onboarding flow of your own

An app replacing a tour it already shipped has users who have seen it. Retire
what that flow taught, once, as a migration:

```dart
for (final id in previouslyTaught) {
  await ledger.markRetired(id);
}
```

`markRetired` rather than `markShown`, because retiring costs nothing and
marking shown spends the upgrader's earned budget on lessons they have already
had. The flag names belong to the app that wrote them, so the migration does
too — register it with `CarinaRegistry`'s runner and it runs once per install.

### Prefixes an app already ships

A tour of its own usually means stores of its own. Both guidance stores take
the prefixes they key under, so an adopting app points them at what its
releases already wrote instead of copying six key families across by hand:

```dart
GuidanceEngine(
  ledger: GuidanceLedger(
    offeredPrefix: 'tip_offered_',
    shownPrefix: 'tip_shown_',
    retiredPrefix: 'tip_retired_',
  ),
  tracker: GuidanceProgressTracker(
    counterPrefix: 'tip_progress_',
    statePrefix: 'tip_state_',
    usedPrefix: 'tip_progress_used_',
  ),
  catalog: lessons,
);
```

All six are optional; left unset, the keys are carina's own
`carina_guidance_*` as before. A used-flag prefix may nest inside the counter
prefix — fablum's `tip_progress_used_` sits inside its `tip_progress_` —
because a flag is resolved by its boolean value before any counter prefix is
considered. The counter and state prefixes must not nest in each other: both
hold numbers, so nothing could tell which one a key belongs to, and a re-arm
would clear the state it exists to keep.

## Analytics

Four facts go through the Phase 6 analytics slot, which is a no-op until an
app installs a backend:

| Event | Emitted from |
|---|---|
| `guidance_offered` | `markShown`, once the offer stuck |
| `guidance_step_viewed` | `SpotlightPresenter`, per step the user reaches |
| `guidance_dismissed` | `markTaught` |
| `guidance_completed` | `markCompleted` |

Each carries `lesson_id`, `surface` and `tier`; the step event adds
`step_index` and `step_count`. No copy is ever a parameter: copy is app
content and may carry a title the user typed.

The step event is the renderer's rather than the engine's, and it is the only
one that is. The engine hears that a lesson was offered and how it ended, so
where in a sequence people give up is a fact only the thing drawing the
sequence has. Pass `analytics:` to `SpotlightPresenter` to collect it; leave
it off and nothing is reported.

## Opting out

Nothing in `carina.dart` exports this facet. An app that never imports
`package:carina/guidance.dart` pays nothing for it — no widget, no store key
and no listener — which is also why the renderers live here rather than in the
design system, whose barrel every carina app imports.
