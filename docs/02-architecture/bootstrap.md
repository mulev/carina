# Bootstrap

An app's `main.dart` is one call:

```dart
import 'package:carina/carina.dart';

import 'carina.g.dart';

void main() => runCarina(
  CarinaConfig(
    appId: carinaAppId,
    appName: carinaAppName,
    slots: CarinaSlots(home: (context) => const HomeScreen()),
  ),
);
```

Everything below describes what that call does, and the five places an app can
change it without forking carina.

## The boot order

`runCarina` opens the debug log sink, enters the zone that mirrors `print`
into it, and then runs the steps `bootCarina` owns. The order is not
arbitrary — each row says what breaks if the step moves up.

| # | Step | Why here |
|---|---|---|
| 1 | `openDebugLogSink(const String.fromEnvironment('DEBUG_LOG_DIR'))` | The zone's `print` hook needs the sink before the zone exists. |
| 2 | `runZoned(…, zoneSpecification:)` | Everything after it runs inside the zone, or its `print` output is lost. |
| 3 | `CarinaWidgetsBinding.ensureInitialized(create: config.createBinding)` | The binding must be the first thing a Flutter process constructs; a plugin call before it throws. |
| 4 | `carinaRootIsolateToken = RootIsolateToken.instance` | Captured on the root isolate, so a background isolate can attach the binary messenger before it touches a channel. |
| 5 | `WindowOrientationLock.install()`, when `lockOrientation` is on | It installs a metrics observer, so it has to precede the first frame. Reading the window once instead left a foldable that launched folded portrait-locked for the session. |
| 6 | `ErrorWidget.builder = config.slots.errorSurface` | The earliest a build error can be rendered is the first `runApp` frame. |
| 7 | `CarinaRegistry.register(config.services)` | Subsystems come up before the handlers that report into them, and the trace of row 8 opens inside this step. |
| 8 | `Observability.performanceMonitor.startTrace('app_startup')` | On the first registration that makes it recordable: any earlier and it lands on the no-op monitor, any later and it stops covering the subsystems it exists to measure. An app that registers no monitor gets the no-op trace after the loop. |
| 9 | `FlutterError.onError`, `platformDispatcher.onError` | After registration, for the same reason: they forward to the crash reporter. |
| 10 | `runApp(CarinaApp(config:, startupTrace:))` | Last. Everything above is what the first frame assumes. |

`bootCarina` is steps 3–9 without `runApp`, and it is public so the order can
be asserted in a test rather than only observed in a running app. It returns
the startup trace and the id of the registration that failed, if one did.

## What carina boots, and what your app boots

Carina owns the order. What goes in it is yours. A step that names a concept
only your app has — an import queue, a thumbnail pipeline, a car-audio
binding — stays in the app and reaches carina through `onReady`, `onResumed`
or a registration. Of the eleven steps fablum's own `main()` runs, three are
in that category and stayed there: `CategorizationQueue`,
`CbzThumbnailPipeline` and the CarPlay content registration.

## The five override tiers

Each tier is a different size of change. Use the smallest one that does what
you need; nothing here requires forking carina.

### Tier 1 — `CarinaConfig`

Values. The app id, the name, the splash floor, whether the orientation lock
is installed, what runs before the first frame:

```dart
CarinaConfig(
  appId: carinaAppId,
  appName: carinaAppName,
  slots: CarinaSlots(home: (context) => const LibraryScreen()),
  splashMinimumDuration: const Duration(milliseconds: 900),
  lockOrientation: false,
  onReady: openDatabaseAndSeed,
  onResumed: scanDocumentsFolder,
  onDispose: unbindCarContent,
);
```

`onReady` is the work the splash waits for. The splash clears when both it and
the floor are done, so a fast cold start does not flash.

`onDispose` is its mirror at the other end: carina's shell calls it as it is
torn down, before unhooking its own listeners, so whatever the app bound in
`onReady` — a listener, a timer, a platform binding — comes back off while
everything it bound against is still standing.

### Tier 2 — theme tokens

Hand carina the tokens you want different. Everything you leave alone stays on
carina's own value — see [theme-tokens.md](../03-design-system/theme-tokens.md).

```dart
CarinaConfig(
  …,
  themeOverrides: CarinaThemeOverrides(
    lightColors: CarinaColorScheme.light.copyWith(primary: brandGreen),
    darkColors: CarinaColorScheme.dark.copyWith(primary: brandGreen),
  ),
);
```

### Tier 3 — the service registry

A subsystem that has to be live before the first frame is a
`CarinaRegistration`: an id, how to bring it up, how to take it back down, and
whether the launch can honestly continue without it.

```dart
CarinaConfig(
  …,
  services: [
    CarinaRegistration(
      // The three Firebase names below come from `package:carina_firebase`.
      id: 'observability',
      apply: () => bootstrapObservability(
        initializeBackend: () => Firebase.initializeApp(),
        buildServices: () => ObservabilityServices(
          crashReporter: FirebaseCrashReporter(),
          performanceMonitor: FirebasePerformanceMonitor(),
        ),
      ),
      rollback: Observability.reset,
      // The one subsystem this app will not run blind without.
      isRequired: true,
    ),
    CarinaRegistration(
      id: 'connectivity',
      apply: ConnectivityService.instance.initialize,
      rollback: ConnectivityService.instance.dispose,
    ),
  ],
);
```

`CarinaRegistry.register` applies them in order and never throws. Each
registration is optional unless it is marked `isRequired: true`.

An **optional** failure is recorded through `onError` and skipped: the
registrations that already came up stay up, the ones behind it are still
applied, and the launch continues. A session that loses its connectivity probe
because the categorization queue failed is blind in more places than it needs
to be.

A **required** failure comes back as `CarinaBootResult.failedRegistration`,
and `runCarina` logs it and never calls `runApp` — the launch does not happen.
Mark the subsystem the app cannot honestly run without; the crash reporter is
the usual one, since every failure after it is recorded into a no-op.

`rollback` undoes the failing registration's **own** partial state, so a
half-registered subsystem — "crash reporting is live, the performance monitor
is silently a no-op" — never survives its own failure. It is optional: a
subsystem with nothing to take back down — a registration that only reads a
file, or one whose teardown is the process exiting — omits it, and the failure
path skips it. Inventing an empty closure to satisfy the type says "this was
torn down" when nothing was.

This is a list of closures, not a container: there is no injector, no service
locator, and nothing to resolve at runtime.

### Tier 4 — UI slots

`CarinaSlots` is the set of widgets the shell mounts. `home` is required.
`splash` and `errorSurface` have carina defaults. `paywall` and
`guidanceOverlay` have none, because a null slot is also how you opt out of
those subsystems.

```dart
CarinaSlots(
  home: (context) => const LibraryScreen(),
  splash: (context) => const BrandedSplash(),
  errorSurface: (details) => const MyErrorPage(),
  guidanceOverlay: (context, child) => GuidanceHost(child: child),
);
```

`guidanceOverlay` decorates rather than replaces: it receives the live child
and returns a tree wrapping it. The shell composes splash-or-home first, then
guidance, then the debug overlay, so the overlay sits above everything.

The default `errorSurface` keeps Flutter's red box in a debug build and shows
one localized line in release. That line tolerates having no `Localizations`
above it, because an error can escape before the shell is mounted; it renders
English in that case rather than throwing a second error on top of the first.

### Tier 5 — opt out

A subsystem an app never names is never linked into its binary. There is no
`enableX` flag anywhere in `CarinaConfig`, deliberately: a flag has to be read
by code that imports the subsystem, and that import is the cost. An empty
`services` list, a null `paywall`, an absent `debugActions` — those compile the
subsystem out.

The same rule shapes the root library. `package:carina/carina.dart` pulls in
the facets the shell itself mounts — design system, l10n, layout,
observability, services, debug — and nothing else. The item store and the image
pipeline are separate imports, and
`test/bootstrap/carina_boot_integration_test.dart` fails if either becomes
reachable from the root barrel.

## The binding seam

A Flutter process constructs exactly one binding, and it has to be the first
thing it constructs. Since `runCarina` is the first code to run, an app can
only install its own binding if carina takes the constructor:

```dart
class FablumWidgetsBinding extends CarinaWidgetsBinding {
  @override
  void handleMetricsChanged() { … }
}

CarinaConfig(…, createBinding: FablumWidgetsBinding.new);
```

Carina's own `CarinaWidgetsBinding` drops phantom `Offset.zero` pointer events
that iPadOS 26.1+ injects through
`FlutterViewController.scrollViewShouldScrollToTop:`
([flutter#177992](https://github.com/flutter/flutter/issues/177992)). Both
donor apps carried a byte-identical copy of that workaround.

`ensureInitialized` consults `create` only when a binding actually has to be
built. A process that already has one — a test suite, a host that booted
Flutter itself — keeps it, because constructing a second binding is what
`BindingBase` throws on.

## Startup migrations

A one-time pass over an app's data is an id and a closure:

```dart
CarinaConfig(
  …,
  migrations: [
    CarinaMigration(id: 'language_backfill_v1', run: runLanguageBackfill),
    CarinaMigration(id: 'cover_format_v1', run: runCoverFormatMigration),
  ],
);
```

Carina keeps the ran-flag under `carina.migration.<id>` in
`SharedPreferences`, so adding a pass does not mean inventing a preference key.
Bump the id (`…_v2`) when a pass has to run again.

An app adopting carina has usually run some of these passes already, under a
flag of its own. `alreadyRan` answers for it, and carina never learns what
that flag is:

```dart
CarinaMigration(
  id: 'cover_format_v1',
  run: runCoverFormatMigration,
  alreadyRan: () async =>
      (await SharedPreferences.getInstance())
          .getBool('cover_format_migration_v1_done') ??
      false,
);
```

A `true` answer is written into carina's ledger, so the app is asked once and
can drop the check a release later. An answer that throws is reported to
`onError` and the pass retries next launch — a failed read is not permission
to re-run something that rewrites files.

The rules the runner enforces:

- Passes run in list order, after the splash clears and after the next frame.
  They are CPU-heavy, and the frames the user is watching come first.
- A pass is flagged only once it completes. An interrupted first run retries on
  the next launch.
- A pass that throws is reported to `onError` and does not stop the ones behind
  it. `CarinaApp` wires `onError` to the crash reporter.
- Between one pass and the next there is a settle delay, three seconds by
  default, paid whether or not the first one did any work. The delay is not
  only about the pass before it: the frames after the first are still being
  built, and an upgrading install — every earlier pass already flagged — would
  otherwise run its one remaining pass straight into them.

This runner is about app data. The item store's own schema versioning is a
different thing, runs inside the store when it opens, and is described in
[item-store.md](item-store.md).

## The debug overlay

`debugActions` is built lazily, from a `BuildContext`, so an action can reach
the live tree:

```dart
CarinaConfig(
  …,
  debugActions: (context) => [
    ...CarinaDebugActions.builtIn,
    CarinaDebugAction(label: 'Reset library', panelBuilder: _resetPanel),
  ],
);
```

The shell mounts the overlay only in a debug build and only when
`debugActions` is non-null, so the whole branch is dropped from a release
binary. It subscribes to the native shake channel named by `shakeChannel`,
which defaults to `<appId>/shake` — the name both donor apps register — and
can be set with `shakeChannelName`.

`debugTriggers` adds the app's own trigger streams to that one. It is a
builder, like `debugActions`, so the sensor plugin behind it is touched only
in the debug build that mounts the overlay:

```dart
CarinaConfig(
  …,
  debugActions: (context) => CarinaDebugActions.builtIn,
  debugTriggers: () => [
    carinaShakeTrigger(
      accelerometerEventStream().map(
        (e) => CarinaAcceleration(x: e.x, y: e.y, z: e.z),
      ),
    ),
  ],
);
```

Every source shares one 500 ms debounce, so a physical shake that reaches both
the sensor stream and the native channel counts as one toggle. Passing
triggers without `debugActions` mounts nothing — there is no overlay to
toggle. Trigger sources are described in
[debug-tools.md](../04-development/debug-tools.md).

## A complete `main.dart`

```dart
import 'package:carina/carina.dart';
import 'package:carina_firebase/carina_firebase.dart'; // registerFirebaseObservability

import 'carina.g.dart';

void main() => runCarina(
  CarinaConfig(
    appId: carinaAppId,
    appName: carinaAppName,
    slots: CarinaSlots(
      home: (context) => const HomeScreen(),
      splash: (context) => const FablumSplash(),
    ),
    themeOverrides: fablumTokens,
    services: [registerFirebaseObservability, registerConnectivity],
    migrations: [
      CarinaMigration(id: 'language_backfill_v1', run: runLanguageBackfill),
      CarinaMigration(id: 'cover_format_v1', run: runCoverFormatMigration),
    ],
    debugActions: (context) => FablumDebugActions.all(context),
    onReady: openDatabaseAndSeed,
    onResumed: scanDocumentsFolder,
  ),
);
```
