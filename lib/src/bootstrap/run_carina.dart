import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../layout/window_orientation_lock.dart';
import '../utils/carina_logger.dart';
import '../observability/observability.dart';
import 'carina_app.dart';
import 'carina_config.dart';
import 'carina_registry.dart';
import 'carina_widgets_binding.dart';
import 'debug_log_sink.dart';

/// Captured by [bootCarina] so a background isolate can attach the binary
/// messenger with `BackgroundIsolateBinaryMessenger.ensureInitialized` before
/// it touches a platform channel.
///
/// Null where the platform reports no root isolate, which is what a unit test
/// run looks like.
RootIsolateToken? carinaRootIsolateToken;

/// What [bootCarina] completed, for the shell and for tests.
///
/// [failedRegistration] is the required registration that stopped the boot,
/// null when the boot ran. An optional registration that failed is reported
/// through the registry's `onError`, not here.
typedef CarinaBootResult = ({
  PerformanceTrace? startupTrace,
  String? failedRegistration,
});

/// Boots carina and runs the app. An app's `main.dart` is this call and the
/// config it passes.
void runCarina(CarinaConfig config) {
  final logSink = openDebugLogSink(
    const String.fromEnvironment('DEBUG_LOG_DIR'),
  );
  runZoned(
    () async {
      final boot = await bootCarina(config);
      if (boot.failedRegistration != null) {
        // As main did: a required subsystem that did not come up means the
        // launch does not happen (`3eb75a2e:lib/main.dart:30,65` — a throw,
        // and `runApp` never reached).
        CarinaLogger.error(
          'boot stopped: required registration ${boot.failedRegistration} '
          'failed',
          channel: 'BOOTSTRAP',
        );
        return;
      }
      runApp(CarinaApp(config: config, startupTrace: boot.startupTrace));
    },
    zoneSpecification: logSink == null
        ? null
        : ZoneSpecification(
            print: (self, parent, zone, line) {
              parent.print(zone, line);
              logSink.writeln(line);
            },
          ),
  );
}

/// Everything [runCarina] does except `runApp`, in the documented order:
/// binding → root isolate token → orientation lock → error surface →
/// registrations, with the startup trace opening on the first one that can
/// record it → error handlers.
///
/// Separate from [runCarina] so the order is assertable in a test rather than
/// only observable in a running app.
@visibleForTesting
Future<CarinaBootResult> bootCarina(CarinaConfig config) async {
  // First, always: a plugin call before the binding exists throws, and the
  // binding can only be chosen once per process.
  CarinaWidgetsBinding.ensureInitialized(create: config.createBinding);
  carinaRootIsolateToken = RootIsolateToken.instance;

  // An observer, not a one-shot reading, so a foldable that launches folded is
  // not locked that way for the session.
  if (config.lockOrientation) await WindowOrientationLock.install();

  // The earliest a build error can be rendered is the first `runApp` frame.
  ErrorWidget.builder = config.slots.errorSurface;

  // The startup trace opens inside the loop below, on the first registration
  // that makes it recordable — an app declares observability first — so the
  // span still covers the subsystems that come after it, as main's did before
  // connectivity and categorization (`3eb75a2e:lib/main.dart:37-39`, before
  // `:50` and `:53`). Any earlier and it lands on the no-op monitor and
  // records nothing.
  PerformanceTrace? trace;

  // Subsystems come up before the handlers that report into them.
  final failed = await CarinaRegistry.register(
    config.services,
    onApplied: (_) {
      if (trace == null && Observability.performanceMonitor.isEnabled) {
        trace = Observability.performanceMonitor.startTrace('app_startup')
          ..start();
      }
    },
    // Through the logger, so an app whose sink forwards errors to its crash
    // reporter hears about a subsystem that never came up, and through the
    // reporter directly, so the record carries the error and its stack. The
    // reporter is the no-op until observability registers, so a failure of
    // observability itself degrades to the log line rather than being
    // recorded into nothing.
    onError: (id, error, stack) {
      CarinaLogger.error(
        '$id failed to register',
        error: error,
        stackTrace: stack,
      );
      Observability.crashReporter.recordError(error, stack).ignore();
    },
  );

  // No registration brought a monitor up: the span lands on the no-op monitor,
  // as it does today, and boot still returns a trace.
  trace ??= Observability.performanceMonitor.startTrace('app_startup')..start();

  // After registration, so they forward to a live crash reporter.
  //
  // Chained, never replaced: the handler already installed is Flutter's
  // `presentError` in an app and the test binding's own reporter under
  // `flutter_test`. Dropping it cost a whole integration suite — a failing
  // `expect` on a device reached the crash reporter instead of the binding,
  // so the run reported "A test overrode FlutterError.onError", named no
  // assertion, and hung (measured 2026-11-07 on the reference app).
  final inheritedOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    Observability.crashReporter.recordFlutterError(details).ignore();
    inheritedOnError?.call(details);
  };
  // The real dispatcher, not `WidgetsBinding.instance.platformDispatcher`:
  // under `flutter_test` that one is a wrapper whose `onError` setter drops
  // the handler, so the app would ship an error path no test ever exercises.
  PlatformDispatcher.instance.onError = (error, stack) {
    Observability.crashReporter.recordError(error, stack, fatal: true).ignore();
    return true;
  };

  return (startupTrace: trace, failedRegistration: failed);
}
