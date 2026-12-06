# Debug Tools

Carina ships a draggable DEV badge that opens a sheet of debug actions. The
badge is an affordance; the actions are mostly the app's. Carina contributes
two that have no domain in them, and an app appends the rest.

```dart
import 'package:carina/debug.dart';
```

## Mounting it

Carina never decides when the overlay exists. Mount it under `kDebugMode` so
the Dart compiler drops the whole branch — overlay, panels and triggers — out
of release builds.

```dart
Widget home = MyHome();
if (kDebugMode) {
  home = CarinaDebugOverlay(
    actions: [...CarinaDebugActions.builtIn, ...myAppDebugActions],
    triggers: [
      EventChannel('dev.example.myapp/shake')
          .receiveBroadcastStream()
          .cast<void>(),
    ],
    child: home,
  );
}
```

`CarinaDebugOverlay` is a plain widget, so it works anywhere in the tree below
a `MaterialApp`. It draws its badge in a `Stack` over `child` and adds nothing
else to the layout — no safe-area contract, no height to publish, nothing for
a toast or a bottom dock to avoid.

An app that boots through `runCarina` mounts nothing itself: it names
`debugActions` in its `CarinaConfig` and the shell hosts the overlay above
every route, splash included. Mounting it inside one screen covers only that
screen — the splash, and anything pushed over it, loses the badge.

```dart
CarinaConfig(
  …,
  debugActions: (context) => CarinaDebugActions.builtIn,
  debugTriggers: () => [myShakeStream],
);
```

## The DEV badge

The badge starts above the bottom-right corner and is dragged anywhere inside
the window. Its position lives in widget state, so it survives hiding and
restoring but resets on relaunch.

| Gesture | Effect |
|---|---|
| Tap | Open the dev-tools sheet |
| Drag | Move the badge, clamped to the window |
| Long-press | Hide the badge — the app then looks like an ordinary session |
| A `triggers` event | Toggle the badge, debounced 500 ms across all sources |
| `Ctrl+\` | Toggle the badge; needs no trigger at all |

Hiding is how a developer takes a clean screenshot. The trigger and the
keyboard shortcut are how the badge comes back.

## Triggers

`triggers` is a `List<Stream<void>>`. Every event on any of them toggles the
badge, and one 500 ms debounce is shared across the whole list — two sources
firing on the same physical shake count as one toggle.

Carina supplies no trigger, and deliberately no sensor dependency. A federated
sensor plugin is registered at build time, so it would land in the binary of
every app that depends on carina whether or not that app ever mounts the
overlay. The app owns the sensor; carina owns the threshold and the debounce.

For an accelerometer, adapt the app's own plugin stream and hand it to
`carinaShakeTrigger`:

```dart
CarinaDebugOverlay(
  triggers: [
    carinaShakeTrigger(
      accelerometerEventStream().map(
        (e) => CarinaAcceleration(x: e.x, y: e.y, z: e.z),
      ),
    ),
  ],
  // ...
)
```

Through `CarinaConfig`, the same list goes to `debugTriggers`, a builder so
the sensor plugin behind it is touched only in the debug build that mounts the
overlay. The shell adds the native shake channel named by `shakeChannel` to
whatever the builder returns, and the debounce is shared across all of them.

`carinaShakeTrigger` emits once per reading whose **largest absolute axis**
reaches `kCarinaShakeThreshold` (15 m/s²) — a peak axis, not a vector sum, so
a device resting flat at 9.8 never trips it. Pass `threshold:` to tune it.

On the iOS simulator the reliable path is the native one: a `UIWindow`
subclass that intercepts `sendEvent` and publishes on an `EventChannel`, wired
in `AppDelegate.swift`. Those files live in the app's Xcode project — a Dart
package has none — so the app owns that half too and passes the channel stream
in as a trigger. **Device > Shake** (`Cmd+Ctrl+Z`) then toggles the badge.

## The dev-tools sheet

Tapping the badge opens a `CarinaBottomSheet` titled "Dev Tools" listing every
action in order, then a divider, then **Hide overlay**. Tapping an action
closes that sheet and opens a second one titled with the action's label,
holding whatever its `panelBuilder` returns.

A `CarinaDebugAction` is a label and a builder:

```dart
const CarinaDebugAction({required String label, required WidgetBuilder panelBuilder});
```

## The two built-in actions

| Action | What it opens |
|---|---|
| Fire toasts | A 1–5 stepper that fires that many toasts, for checking stacking and safe-area behaviour on a device |
| Locale override | Every locale `CarinaLocalizations` supports; tapping one switches the running app to it |

`CarinaDebugActions.builtIn` is a `const` list in that order, and
`CarinaDebugActions.fireToasts` and `.localeOverride` name the two
individually — an app whose menu has a settled order places them in it rather
than having carina's two decide where the app's own begin. The locale panel
writes to `LocaleNotifier` from the `services` facet, so the override only
reaches the screen when the app's `MaterialApp` reads
`LocaleNotifier.instance.locale` and rebuilds on its notifications:

```dart
ListenableBuilder(
  listenable: LocaleNotifier.instance,
  builder: (_, _) => MaterialApp(
    locale: LocaleNotifier.instance.locale,
    // ...
  ),
)
```

Nothing is persisted: the override lasts until the app restarts, which is what
a debug picker wants.

## Adding an app action

Append to the built-ins. There is no register/unregister API — a list literal
already composes, and no app has ever needed to mutate its action list after
construction.

```dart
CarinaDebugOverlay(
  actions: [
    ...CarinaDebugActions.builtIn,
    CarinaDebugAction(
      label: 'Reset onboarding',
      panelBuilder: (_) => const ResetOnboardingPanel(),
    ),
  ],
  child: home,
)
```

Panels are ordinary widgets. Three chrome primitives keep them looking alike:

| Widget | Renders |
|---|---|
| `CarinaDebugButtonRow` | A row of equal-width buttons from `CarinaDebugButtonSpec` specs |
| `CarinaDebugSectionHeader` | An uppercase section label |
| `CarinaDebugMetricRow` | A label opposite a value |

`CarinaDebugButtonSpec.primary` defaults to `false`, so an outlined button
names only its label and its handler.

A panel that wants to close its own sheet calls `Navigator.pop(context)`, as
the fire-toasts panel does before firing.

A panel is built inside the sheet's own `ListView`, so it is laid out with
**unbounded height**. A panel that contains its own list gives that list
`shrinkWrap: true` and `physics: const NeverScrollableScrollPhysics()`, and
never wraps it in `Flexible` or `Expanded`: under an unbounded constraint
`Flexible` is skipped by `RenderFlex`, and a shrink-wrapped list with default
physics keeps a drag recognizer it has no extent to use — it wins the gesture
arena and the sheet never scrolls.

## Launching with `carina run`

The badge is only half of a debug session; the other half is the transcript.
`carina run` (see [cli.md](cli.md)) launches the debug build under BSD
`script(1)`, so hot reload keeps working and the whole session is captured:

```
$ carina run
Device:  Pixel 8 • 4A1B2C3D • physical
Log:     test_logs/debug_output/20261107_094512.log
```

One or two files land in `test_logs/debug_output/`, written by two different
processes:

| File | Written by | Holds | When |
|---|---|---|---|
| `<stamp>.log` opened at launch | `script(1)` | the terminal session as it appeared on screen (the build, the Flutter tooling, the app's stdout), rewritten as plain text when the session ends | always |
| `<stamp>.log` opened at boot | the app, through `openDebugLogSink` | the `print` mirror of the boot zone, which survives a terminal that scrolled away | only on a target that shares this filesystem |

The second one exists because `carina run` computes the directory and hands
it to the app as the `DEBUG_LOG_DIR` dart-define, which
[bootstrap.md](../02-architecture/bootstrap.md) lists as step 1 of the boot
order: the sink has to exist before the zone that mirrors into it. The two
stamps are seconds apart and cannot collide, because a debug build stands
between them.

**Carina passes that define to an iOS simulator and to nothing else.** A
simulator is a host process and can write a host path; a physical phone
resolves the same absolute path against its own storage, and an Android
emulator is a VM with storage of its own. Handing either one a path it cannot
resolve buys nothing, so `carina run` does not — it prints a line under `Log:`
saying the mirror is off, and the `script` transcript carries the whole
session. A hand-rolled `flutter run --dart-define=DEBUG_LOG_DIR=…` on a phone
still reaches the sink's refusal, which says what happened and where the
output is rather than reading like a crash; a debug convenience must never be
the reason a launch fails.

Add `test_logs/` to the app's `.gitignore` — the generated app already has it.

## What stays app-owned

Carina takes the affordance and leaves the content. An action that reads or
writes a business rule — unlock state, deduplication thresholds, a catalog
error simulator, anything that touches a repository — belongs in the app's own
action list, because carina has no such rule to debug. The iOS shake wiring
(`ShakeWindow.swift`, the `AppDelegate.swift` `EventChannel`) is app-owned for
the same reason: it lives in a project carina does not have.

## Mounting contract

Two `CarinaConfig` fields carry the per-app half of the mount:

| Field | Type | Default | Why |
|---|---|---|---|
| `debugShakeChannel` | `String?` | `null` | The native `EventChannel` name the app's `ShakeWindow` publishes on. The name contains the app's bundle id, so carina can never hold it; `null` means no native trigger, which is correct on Android, on desktop and in tests. |
| `debugActions` | `List<CarinaDebugAction>` | `const []` | The app's own action list, concatenated after `CarinaDebugActions.builtIn`. |

Both land with the bootstrap facet, which is also the only place `kDebugMode`
is read.
