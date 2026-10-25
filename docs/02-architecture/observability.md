# Observability

Four service slots, one guarded bootstrap, and the sink that turns a logged
error into a crash report. Carina names no backend: every slot holds a contract
it defines itself, defaulting to a no-op, and an app hands in the adapters it
has.

```dart
import 'package:carina/observability.dart';          // backend-agnostic
import 'package:carina/observability_firebase.dart'; // opt-in, Firebase only
```

## Layout

```
lib/
├── observability.dart                 # the facet barrel
├── observability_firebase.dart        # the Firebase sub-facet barrel
└── src/observability/
    ├── analytics_service.dart         # contract + NoOpAnalyticsService
    ├── crash_reporter.dart            # contract + NoOpCrashReporter
    ├── performance_monitor.dart       # contract + NoOpPerformanceMonitor
    ├── remote_config_service.dart     # contract + NoOpRemoteConfigService
    ├── observability.dart             # the four-slot registry
    ├── observability_bootstrap.dart   # the guard and its rollback
    ├── crash_reporter_log_sink.dart   # utils' CarinaLogSink, implemented
    └── firebase/                      # five adapters, reachable only from
        ├── firebase_analytics_service.dart       # observability_firebase.dart
        ├── firebase_crash_reporter.dart
        ├── firebase_observability.dart
        ├── firebase_performance_monitor.dart
        └── firebase_remote_config_service.dart
```

## The registry

`Observability` holds one live implementation per concern. Every slot starts as
a no-op, so a call site never null-checks and an app with no backend behaves
exactly like one whose backend is unreachable.

```dart
Observability.crashReporter.log('opened the store');
Observability.performanceMonitor.startTrace('import').start();
await Observability.analytics.logEvent('item_opened');
final limit = Observability.remoteConfig.getInt('max_parallel_downloads');
```

| Slot | Contract | Ported from |
|---|---|---|
| `crashReporter` | `CrashReporter` | fablum `lib/core/services/observability/crash_reporter.dart` |
| `performanceMonitor` | `PerformanceMonitor` | fablum `lib/core/services/observability/performance_monitor.dart` |
| `analytics` | `AnalyticsService` | komiro `@carina-donor` `lib/core/services/observability/analytics_service.dart` |
| `remoteConfig` | `RemoteConfigService` | komiro `@carina-donor` `lib/core/services/observability/remote_config_service.dart` |

fablum dropped analytics and remote config after its 3.0.0; komiro kept both
contracts live with passing tests and a four-slot registry. Carina ships the
union — the two contracts cost nothing until an app registers an adapter, and
the Firebase adapters that do cost a dependency sit behind the second import.

The registry is static state, which is deliberate: it is the service-registry
tier of carina's override surface, read from call sites that have no injection
point. `Observability.reset()` is what keeps that testable — every suite calls
it in `tearDown`, and `bootstrapObservability` calls it to roll back.

## The guarded bootstrap

Observability is not worth a launch failure. A device with no Play Services, a
missing config file or an offline first run must still open the app, so
registration runs inside one guard that reports success rather than throwing:

```dart
final live = await bootstrapObservability(
  initializeBackend: () => MyBackend.start(),
  buildServices: () => (
    crashReporter: MyCrashReporter(),
    performanceMonitor: null, // a slot left out stays a no-op
    analytics: null,
    remoteConfig: null,
  ),
  onError: (error, stack) => CarinaLogger.error('no observability', error: error),
);
```

Two shapes carry the design:

- **`buildServices` is a callback, not a value.** Concrete adapters read their
  backend's singleton in the constructor, and that throws until the backend is
  up. Building them earlier is one of the failures this guard absorbs.
- **The rollback is all-or-nothing.** If anything fails part-way, every slot
  goes back to its no-op. The services share one backend, so a partial
  registration means that backend is unhealthy, and "crash reporting is live
  but performance is silently off" is a worse state to debug than
  "observability is off".

## The log sink

[`utils`](utils.md) defines `CarinaLogSink` and never names a crash reporter.
This facet supplies the implementation, so a logged warning becomes a
breadcrumb and a logged error becomes a non-fatal report:

```dart
CarinaLogger.sink = const CrashReporterLogSink();
```

One line at startup, after the bootstrap. `CrashReporterLogSink` reads the
registry on every call rather than capturing a reporter, which is what makes
install order irrelevant and the rollback honest: before registration — and
again after a rollback — `isEnabled` is false and every record is dropped,
with nothing to reinstall.

`CarinaLogger` composes the `[WARNING] message — error` text before the seam,
so the sink passes a warning to `CrashReporter.log` verbatim. `debug` and
`info` never cross the seam.

The dependency runs one way: `observability` imports `utils`, never the
reverse.

## The Firebase sub-facet

`package:carina/observability_firebase.dart` is a second published entrypoint,
not part of the first. That split is what makes Firebase opt-in: nothing
reachable from `observability.dart` names a `firebase_*` package, so an app
that never imports the sub-facet tree-shakes all five adapters.

```dart
await registerFirebaseObservability(
  options: DefaultFirebaseOptions.currentPlatform, // the app's generated file
  buildServices: () => (
    crashReporter: FirebaseCrashReporter(),
    performanceMonitor: FirebasePerformanceMonitor(),
    analytics: FirebaseAnalyticsService(),
    remoteConfig: FirebaseRemoteConfigService(),
  ),
);
```

`options` is a parameter because `DefaultFirebaseOptions` is generated per app
and cannot live in a framework. The call returns whether the services went
live — a backend that is down is information the app can act on, not something
to discover later from silent no-ops.

**The cost, recorded rather than hidden.** pub has no per-facet optional
dependency, so `firebase_core`, `firebase_crashlytics`, `firebase_performance`,
`firebase_analytics` and `firebase_remote_config` (all BSD-3-Clause) resolve for
every consumer, and the Flutter tool registers their native plugins in every app
that depends on carina. Dart tree-shaking removes the adapter classes an app
never imports; the native plugin registration is not removed. Phase 31 measures
the subsystems-off binary, and that measurement decides whether these adapters
move to a package of their own.

## Testing against this facet

Register fakes through the registry and reset it afterwards:

```dart
tearDown(Observability.reset);
```

Tests for the Firebase adapters use mockito, one spec per test file — the
Firebase SDK types are exactly the "interaction on a type carina does not own"
case described in [the test harness page](../05-testing/test-harness.md).
