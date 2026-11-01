# carina_firebase

The Firebase half of [carina](https://pub.dev/packages/carina)'s observability:
Crashlytics, Performance, Analytics and Remote Config behind the four
interfaces carina publishes, plus the one call that brings Firebase up behind
carina's guarded bootstrap.

```yaml
dependencies:
  carina_firebase: ^0.1.0
```

Not on pub.dev yet: it resolves `carina: ^0.1.0`, so `carina 0.1.0` publishes
first. Until then an app takes both from a checkout by path and overrides
`carina` to the same one.

**A separate package on purpose.** A plugin in a package's pubspec is
registered through `GeneratedPluginRegistrant` in every app that depends on
it, whatever that app imports. Holding the five `firebase_*` plugins here
means an app that wants no Firebase links none of them — it just never adds
this package.

## What it ships

| Class | Carina interface | Backend |
|-------|------------------|---------|
| `FirebaseCrashReporter` | `CrashReporter` | `firebase_crashlytics` |
| `FirebasePerformanceMonitor` | `PerformanceMonitor` | `firebase_performance` |
| `FirebaseAnalyticsService` | `AnalyticsService` | `firebase_analytics` |
| `FirebaseRemoteConfigService` | `RemoteConfigService` | `firebase_remote_config` |

`registerFirebaseObservability` is the fifth export: it calls
`Firebase.initializeApp` and hands the adapters to carina's
`bootstrapObservability`, which registers all four behind one guard.

## Using it

```dart
import 'package:carina/observability.dart';
import 'package:carina_firebase/carina_firebase.dart';

await registerFirebaseObservability(
  options: DefaultFirebaseOptions.currentPlatform, // the app's generated file
  buildServices: () => ObservabilityServices(
    crashReporter: FirebaseCrashReporter(),
    performanceMonitor: FirebasePerformanceMonitor(),
    analytics: FirebaseAnalyticsService(),
    // remoteConfig is left out, so it stays a no-op
  ),
);
```

`options` is a parameter because `DefaultFirebaseOptions` is generated per app
by the FlutterFire CLI and cannot live in a framework. The app still owns its
`google-services.json`, its `GoogleService-Info.plist` and the Gradle plugin
lines Firebase needs.

Nothing here throws at the caller. If Firebase cannot start — no Play
Services, a missing config file, an offline first run — the guard rolls the
registry back to carina's no-ops and the call returns `false`, so the app
opens either way.

## The adapters are thin

Each one forwards to its SDK and adds nothing. The constructors take their
backend so a test can pass a mock; the default reaches `FirebaseX.instance`,
which throws until `Firebase.initializeApp` has completed. That is why
`bootstrapObservability` takes a callback rather than built services.

An app that wants a different vendor writes its own adapter against the same
four interfaces and does not add this package.
