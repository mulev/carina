import 'dart:ui' show PlatformDispatcher;

import 'package:carina/carina.dart';
import 'package:carina/observability.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _home(BuildContext context) => const SizedBox();

class _RecordingTrace implements PerformanceTrace {
  @override
  void start() {}

  @override
  void stop() {}

  @override
  void putAttribute(String name, String value) {}

  @override
  void incrementMetric(String name, [int value = 1]) {}
}

class _RecordingMonitor implements PerformanceMonitor {
  _RecordingMonitor(this.onStartTrace);

  final void Function(String name) onStartTrace;

  @override
  Future<void> initialize() async {}

  @override
  PerformanceTrace startTrace(String name) {
    onStartTrace(name);
    return _RecordingTrace();
  }

  @override
  bool get isEnabled => true;
}

void main() {
  late List<String> steps;
  late ErrorWidgetBuilder originalErrorWidget;
  late void Function(FlutterErrorDetails details)? originalOnError;
  late bool Function(Object error, StackTrace stack)? originalPlatformOnError;

  setUp(() {
    steps = <String>[];
    originalErrorWidget = ErrorWidget.builder;
    originalOnError = FlutterError.onError;
    originalPlatformOnError = PlatformDispatcher.instance.onError;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            steps.add('orientation');
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    ErrorWidget.builder = originalErrorWidget;
    FlutterError.onError = originalOnError;
    PlatformDispatcher.instance.onError = originalPlatformOnError;
    Observability.reset();
  });

  CarinaRegistration recording(
    String id, {
    Object? failWith,
    bool isRequired = false,
  }) => CarinaRegistration(
    id: id,
    apply: () async {
      steps.add('apply:$id');
      if (failWith != null) throw failWith;
    },
    rollback: () => steps.add('rollback:$id'),
    isRequired: isRequired,
  );

  test('runs the documented boot order', () async {
    var errorSurfaceReadyAtFirstApply = false;
    var handlersUntouchedAtTraceStart = false;
    await Observability.initialize(
      performanceMonitor: _RecordingMonitor((name) {
        steps.add('trace:$name');
        handlersUntouchedAtTraceStart = identical(
          FlutterError.onError,
          originalOnError,
        );
      }),
    );

    late CarinaConfig config;
    config = CarinaConfig(
      appId: 'dev.madbunnies.test',
      appName: 'Test',
      slots: const CarinaSlots(home: _home),
      services: [
        CarinaRegistration(
          id: 'a',
          apply: () async {
            steps.add('apply:a');
            errorSurfaceReadyAtFirstApply = identical(
              ErrorWidget.builder,
              config.slots.errorSurface,
            );
          },
          rollback: () {},
        ),
        recording('b'),
      ],
    );

    final result = await bootCarina(config);

    expect(steps, ['orientation', 'apply:a', 'trace:app_startup', 'apply:b']);
    expect(errorSurfaceReadyAtFirstApply, isTrue);
    expect(handlersUntouchedAtTraceStart, isTrue);
    expect(ErrorWidget.builder, same(config.slots.errorSurface));
    expect(FlutterError.onError, isNot(same(originalOnError)));
    expect(PlatformDispatcher.instance.onError, isNotNull);
    expect(result.startupTrace, isNotNull);
    expect(result.failedRegistration, isNull);
    expect(carinaRootIsolateToken, RootIsolateToken.instance);
  });

  test(
    'the startup trace opens as soon as a registration can record it',
    () async {
      // main opened the span the instant something could record it —
      // `3eb75a2e:lib/main.dart:37-39`, right after
      // `registerFirebaseObservability` (`:30-35`) and before connectivity
      // (`:50`) and categorization (`:53`) — so those two awaits were inside
      // the span. No monitor is registered before boot here: the one the
      // trace lands on is the one the first registration brings up.
      final config = CarinaConfig(
        appId: 'dev.madbunnies.test',
        appName: 'Test',
        slots: const CarinaSlots(home: _home),
        services: [
          CarinaRegistration(
            id: 'observability',
            apply: () async {
              steps.add('apply:observability');
              await Observability.initialize(
                performanceMonitor: _RecordingMonitor(
                  (name) => steps.add('trace:$name'),
                ),
              );
            },
          ),
          recording('connectivity'),
        ],
      );

      final result = await bootCarina(config);

      expect(steps, [
        'orientation',
        'apply:observability',
        'trace:app_startup',
        'apply:connectivity',
      ]);
      expect(result.startupTrace, isNotNull);
    },
  );

  test('the error handler boot installs chains to the one it found', () async {
    // Measured 2026-11-07 on the reference app's device suite: boot replaced
    // the handler `flutter_test` had just installed, so a failing `expect`
    // inside an integration test never reached the binding. The run reported
    // "A test overrode FlutterError.onError but ... had unexpected additional
    // errors", named no assertion, and then hung until it was killed.
    final seen = <FlutterErrorDetails>[];
    FlutterError.onError = seen.add;
    final installedBeforeBoot = FlutterError.onError;

    await bootCarina(
      CarinaConfig(
        appId: 'dev.madbunnies.test',
        appName: 'Test',
        slots: const CarinaSlots(home: _home),
        lockOrientation: false,
      ),
    );

    expect(FlutterError.onError, isNot(same(installedBeforeBoot)));

    final details = FlutterErrorDetails(exception: StateError('x'));
    FlutterError.onError!(details);

    expect(seen, [same(details)]);
  });

  test('lockOrientation: false skips the orientation step', () async {
    await bootCarina(
      CarinaConfig(
        appId: 'dev.madbunnies.test',
        appName: 'Test',
        slots: const CarinaSlots(home: _home),
        lockOrientation: false,
        services: [recording('a')],
      ),
    );

    expect(steps, ['apply:a']);
  });

  test('lockOrientation defaults to true and the step runs first', () async {
    await bootCarina(
      CarinaConfig(
        appId: 'dev.madbunnies.test',
        appName: 'Test',
        slots: const CarinaSlots(home: _home),
        services: [recording('a')],
      ),
    );

    // The lock is applied before any registration (`run_carina.dart:83`
    // against `:97`), which is what lets an app that fails to register still
    // come up the right way round.
    expect(steps, ['orientation', 'apply:a']);
  });

  test(
    'an optional failed registration is reported, and boot completes',
    () async {
      final result = await bootCarina(
        CarinaConfig(
          appId: 'dev.madbunnies.test',
          appName: 'Test',
          slots: const CarinaSlots(home: _home),
          lockOrientation: false,
          services: [
            recording('a'),
            recording('b', failWith: StateError('x')),
            recording('c'),
          ],
        ),
      );

      expect(result.failedRegistration, isNull);
      expect(result.startupTrace, isNotNull);
      expect(steps, ['apply:a', 'apply:b', 'rollback:b', 'apply:c']);
    },
  );

  test('a required failure stops the boot and names itself', () async {
    final result = await bootCarina(
      CarinaConfig(
        appId: 'dev.madbunnies.test',
        appName: 'Test',
        slots: const CarinaSlots(home: _home),
        lockOrientation: false,
        services: [
          recording('a'),
          recording('b', failWith: StateError('x'), isRequired: true),
          recording('c'),
        ],
      ),
    );

    expect(result.failedRegistration, 'b');
    expect(steps, ['apply:a', 'apply:b', 'rollback:b']);
  });

  test(
    'createBinding is not consulted when a binding is already live',
    () async {
      // The whole suite runs under the binding `test/flutter_test_config.dart`
      // boots, so this is the branch a test can reach: constructing a second
      // binding is what `BindingBase` throws on, and boot must not do it.
      var built = 0;

      await bootCarina(
        CarinaConfig(
          appId: 'dev.madbunnies.test',
          appName: 'Test',
          slots: const CarinaSlots(home: _home),
          lockOrientation: false,
          createBinding: () {
            built++;
            return CarinaWidgetsBinding();
          },
        ),
      );

      expect(built, 0);
    },
  );
}
