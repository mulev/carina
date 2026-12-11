import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:carina/carina.dart';
import 'package:carina/observability.dart';
import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _home(BuildContext context) => const Text('home');

Widget _splash(BuildContext context) => const Text('splash');

/// Every library reachable from `lib/carina.dart` by following its exports and
/// their imports, as paths relative to `lib/`.
Set<String> _reachableFromRootBarrel() {
  final pattern = RegExp(
    '''^\\s*(?:import|export)\\s+['"]([^'"]+)['"]''',
    multiLine: true,
  );
  final seen = <String>{};
  final pending = <String>['carina.dart'];

  while (pending.isNotEmpty) {
    final current = pending.removeLast();
    if (!seen.add(current)) continue;
    final file = File('lib/$current');
    if (!file.existsSync()) continue;
    for (final match in pattern.allMatches(file.readAsStringSync())) {
      final target = match.group(1)!;
      if (target.contains(':')) continue; // package: or dart:
      pending.add(
        Uri.parse(current).resolve(target).toFilePath(windows: false),
      );
    }
  }
  return seen;
}

void main() {
  late ErrorWidgetBuilder originalErrorWidget;
  late void Function(FlutterErrorDetails details)? originalOnError;
  late bool Function(Object error, StackTrace stack)? originalPlatformOnError;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    originalErrorWidget = ErrorWidget.builder;
    originalOnError = FlutterError.onError;
    originalPlatformOnError = PlatformDispatcher.instance.onError;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async => null,
        );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    ErrorWidget.builder = originalErrorWidget;
    FlutterError.onError = originalOnError;
    PlatformDispatcher.instance.onError = originalPlatformOnError;
    Observability.reset();
    ThemeModeNotifier.resetForTesting();
    LocaleNotifier.resetForTesting();
  });

  CarinaConfig config(
    List<String> log, {
    Object? registrationFails,
    Set<String> requiredIds = const <String>{},
  }) => CarinaConfig(
    appId: 'dev.madbunnies.test',
    appName: 'Test',
    slots: const CarinaSlots(home: _home, splash: _splash),
    services: [
      CarinaRegistration(
        id: 'observability',
        apply: () async {
          log.add('register');
          if (registrationFails != null) throw registrationFails;
        },
        rollback: () {},
        isRequired: requiredIds.contains('observability'),
      ),
      CarinaRegistration(
        id: 'connectivity',
        apply: () async => log.add('connectivity'),
        rollback: () {},
        isRequired: requiredIds.contains('connectivity'),
      ),
    ],
    migrations: [
      CarinaMigration(
        id: 'cover_format_v1',
        run: () async => log.add('migrate'),
      ),
    ],
  );

  /// Boots, mounts a fresh shell — a second launch is a new process, so it
  /// gets a new [State] — and advances past the splash floor.
  ///
  /// `bootCarina` installs the framework error handlers, which `flutter_test`
  /// requires a test to give back before its body ends; they go back here,
  /// before anything can fail.
  Future<CarinaBootResult> bootAndSettle(
    WidgetTester tester,
    CarinaConfig cfg,
  ) async {
    final boot = await bootCarina(cfg);
    FlutterError.onError = originalOnError;
    PlatformDispatcher.instance.onError = originalPlatformOnError;

    await tester.pumpWidget(
      CarinaApp(key: UniqueKey(), config: cfg, startupTrace: boot.startupTrace),
    );
    expect(find.text('splash'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    return boot;
  }

  testWidgets('boots, clears the splash, and migrates exactly once', (
    tester,
  ) async {
    final log = <String>[];

    await bootAndSettle(tester, config(log));

    expect(find.text('home'), findsOneWidget);
    expect(log, ['register', 'connectivity', 'migrate']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('carina.migration.cover_format_v1'), isTrue);

    await bootAndSettle(tester, config(log));

    expect(find.text('home'), findsOneWidget);
    expect(log, [
      'register',
      'connectivity',
      'migrate',
      'register',
      'connectivity',
    ], reason: 'the second boot finds the flag set');
  });

  testWidgets('an optional failed registration keeps its neighbours', (
    tester,
  ) async {
    final log = <String>[];
    final cfg = config(log, registrationFails: StateError('no backend'));

    final boot = await bootAndSettle(tester, cfg);

    expect(boot.failedRegistration, isNull);
    expect(log, [
      'register',
      'connectivity',
      'migrate',
    ], reason: 'connectivity applied behind the one that failed');
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a required registration that fails never mounts the app', (
    tester,
  ) async {
    final log = <String>[];
    final cfg = config(
      log,
      registrationFails: StateError('no backend'),
      requiredIds: const {'observability'},
    );

    // `runCarina`, not `bootAndSettle`: the branch under test is the one that
    // decides whether `runApp` happens at all, and `bootAndSettle` mounts
    // `CarinaApp` itself. Plain pumps drain the boot — the mocked
    // orientation channel and the registrations all settle on the fake clock.
    runCarina(cfg);
    await tester.pump();
    FlutterError.onError = originalOnError;
    PlatformDispatcher.instance.onError = originalPlatformOnError;
    // Past the splash floor, so a mounted shell would have reached its home
    // slot by now.
    await tester.pump(const Duration(seconds: 2));

    expect(log, ['register'], reason: 'connectivity is never reached');
    expect(find.text('splash'), findsNothing);
    expect(find.text('home'), findsNothing);
  });

  testWidgets('a boot that succeeds mounts the app', (tester) async {
    final log = <String>[];

    // `runCarina`, not `bootAndSettle`: this is the branch that reaches
    // `runApp`. The case above covers the one that does not.
    runCarina(config(log));
    await tester.pump();
    FlutterError.onError = originalOnError;
    PlatformDispatcher.instance.onError = originalPlatformOnError;
    await tester.pump(const Duration(seconds: 2));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a failed registration is reported through the logger', (
    tester,
  ) async {
    final errors = <String>[];
    CarinaLogger.sink = _CollectingSink(errors);
    // Forwarding is off in debug mode and in test mode, which is how every
    // other suite keeps the console quiet. This case is about the seam, so it
    // opens it for its own duration.
    CarinaLogger.debugModeOverride = false;
    CarinaLogger.disableTestMode();
    addTearDown(() {
      CarinaLogger.sink = const NoOpCarinaLogSink();
      CarinaLogger.debugModeOverride = null;
      CarinaLogger.enableTestMode();
    });

    await bootAndSettle(
      tester,
      config(<String>[], registrationFails: StateError('no backend')),
    );

    // `debugPrint` left it in the console only; an app whose sink forwards
    // errors to its crash reporter has to hear about a subsystem that never
    // came up.
    expect(errors.any((message) => message.contains('observability')), isTrue);
  });

  group('package:carina/carina.dart', () {
    test('resolves the whole bootstrap surface', () {
      expect(const CarinaSlots(home: _home).home, isNotNull);
      expect(
        const CarinaConfig(
          appId: 'a',
          appName: 'A',
          slots: CarinaSlots(home: _home),
        ).shakeChannel,
        'a/shake',
      );
      expect(CarinaWidgetsBinding.isPhantomZeroPointer, isNotNull);
      expect(CarinaRegistry.register, isNotNull);
      expect(
        const CarinaRegistration(id: 'a', apply: _noop, rollback: _noopSync).id,
        'a',
      );
      expect(const CarinaMigration(id: 'm', run: _noop).id, 'm');
      expect(CarinaStartupMigrations(migrations: const []).migrations, isEmpty);
      expect(CarinaApp.new, isNotNull);
      expect(runCarina, isNotNull);
      expect(bootCarina, isNotNull);
    });

    test('pulls in no opt-in facet', () {
      final reachable = _reachableFromRootBarrel();

      final optIn = reachable
          .where(
            (path) =>
                path.startsWith('src/items/') || path.startsWith('src/images/'),
          )
          .toList();
      expect(
        optIn,
        isEmpty,
        reason:
            'An app that never opens a store or an image cache must not '
            'compile one in: $optIn',
      );
    });
  });
}

Future<void> _noop() async {}

void _noopSync() {}

/// Keeps the message of every error record the logger hands it.
class _CollectingSink implements CarinaLogSink {
  _CollectingSink(this.errors);

  final List<String> errors;

  @override
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (level == CarinaLogLevel.error) errors.add(message);
  }
}
