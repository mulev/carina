# Observability

Four service slots, one guarded bootstrap, and the sink that turns a logged
error into a crash report. Carina names no backend: every slot holds a contract
it defines itself, defaulting to a no-op, and an app hands in the adapters it
has.

```dart
import 'package:carina/observability.dart';            // backend-agnostic
import 'package:carina_firebase/carina_firebase.dart'; // opt-in, Firebase only
```

## Layout

```
lib/
├── observability.dart                 # the facet barrel
└── src/observability/
    ├── analytics_service.dart         # contract + NoOpAnalyticsService
    ├── crash_reporter.dart            # contract + NoOpCrashReporter
    ├── performance_monitor.dart       # contract + NoOpPerformanceMonitor
    ├── remote_config_service.dart     # contract + NoOpRemoteConfigService
    ├── observability.dart             # the four-slot registry
    ├── observability_bootstrap.dart   # the guard and its rollback
    └── crash_reporter_log_sink.dart   # utils' CarinaLogSink, implemented
```

The adapters are a package of their own, next to this one in the repo:

```
packages/carina_firebase/
└── lib/
    ├── carina_firebase.dart           # the package barrel
    └── src/
        ├── firebase_analytics_service.dart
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
the Firebase adapters that do cost a dependency live in `carina_firebase`.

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
  buildServices: () => ObservabilityServices(
    crashReporter: MyCrashReporter(),
    // the other three are left out, so they stay no-ops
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

## The Firebase adapters

They are not in this package. They live in `packages/carina_firebase`, a
sibling package an app adds by name. `carina 0.1.0` is on pub.dev;
`carina_firebase` is not yet, so today an app takes it by path. An app that
also takes carina from the checkout overrides it there too — the adapter asks
for `carina: ^0.1.0`, and a package resolves from one source only:

```yaml
dependencies:
  carina_firebase:
    path: ../carina/packages/carina_firebase

dependency_overrides:
  carina:
    path: ../carina/packages/carina
```

[../04-development/dependencies.md § Releasing the sibling packages](../04-development/dependencies.md#releasing-the-sibling-packages)
records the release order that ends the override and turns this into
`carina_firebase: ^0.1.0`.

That is what makes Firebase opt-in. The five `firebase_*` plugins register
natively in every app that depends on the package declaring them, so the
import boundary was never enough and the package boundary is — see
[overview.md § The plugin problem](overview.md#the-plugin-problem).

```dart
await registerFirebaseObservability(
  options: DefaultFirebaseOptions.currentPlatform, // the app's generated file
  buildServices: () => ObservabilityServices(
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

`registerFirebaseObservability` is the Firebase half of
`bootstrapObservability`, which stays backend-agnostic on purpose: an app on
another vendor writes the same wrapper around its own SDK and nothing in
carina changes.

## Testing against this facet

Register fakes through the registry and reset it afterwards:

```dart
tearDown(Observability.reset);
```

Tests for the Firebase adapters live in `packages/carina_firebase/test/` and use
mockito, one spec per test file — the Firebase SDK types are exactly the
"interaction on a type carina does not own" case described in
[the test harness page](../05-testing/test-harness.md).
