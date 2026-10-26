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
}
```

App-wide reasons go to `GuidanceEngine.inhibitors`. A reason bound to one
screen — a text-to-speech controller disposed with its route — goes to that
screen's `GuidanceContext.inhibitors` instead, so nothing captures a
controller that will outlive it. Both lists are read, engine first.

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

It asks once, on mount, counts the offer only after the presentation has had a
frame — so a refusal costs nothing — and banks the lesson itself on either
banking exit: the user closing it on purpose, or using the control it points
at while it stands. Everything it draws comes from the presenter; the rest of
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
  the larger of that, its own measured gap to the window per edge, and
  `CarinaBottomDock` on the bottom edge — never their sum, because the dock's
  height is measured from the window's bottom and already spans any inset the
  docked surface paints through. See
  [the bottom-edge contract](../03-design-system/bottom-edge-contract.md).

Mount it at the root of a `Stack` and not inside a `SafeArea`: a target's
coordinates come from `localToGlobal`, and the measurement closes a size gap,
not an offset one.

## Presenters

How a lesson is drawn is a separate decision from whether it may be taught,
and the seam between them is one interface:

```dart
abstract interface class GuidancePresenter {
  Widget build(BuildContext context, GuidancePresentation presentation);
}
```

A `GuidancePresentation` carries the lesson, the target's screen rect, the
measured obstructions and the two exits — and nothing else. A renderer cannot
reach the engine, the ledger, or another lesson, which is what keeps "one
engine, two renderers" true rather than aspirational.

Carina's own renderers, and how to pick between them or write a third, are the
second half of this page; they land with the renderer stage of this facet.

## Analytics

The engine reports three facts through the Phase 6 analytics slot, which is a
no-op until an app installs a backend:

| Event | Emitted from |
|---|---|
| `guidance_offered` | `markShown`, once the offer stuck |
| `guidance_dismissed` | `markTaught` |
| `guidance_completed` | `markCompleted` |

Each carries `lesson_id`, `surface` and `tier`. No copy is ever a parameter:
copy is app content and may carry a title the user typed.

## Opting out

Nothing in `carina.dart` exports this facet. An app that never imports
`package:carina/guidance.dart` pays nothing for it — no widget, no store key
and no listener — which is also why the renderers live here rather than in the
design system, whose barrel every carina app imports.
