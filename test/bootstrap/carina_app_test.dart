import 'dart:async';

import 'package:carina/carina.dart';
import 'package:carina/debug.dart';
import 'package:carina/design_system.dart';
import 'package:carina/observability.dart';
import 'package:carina/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _home(BuildContext context) => const Text('home');

Widget _splash(BuildContext context) => const Text('splash');

class _RecordingTrace implements PerformanceTrace {
  int stops = 0;

  @override
  void start() {}

  @override
  void stop() => stops++;

  @override
  void putAttribute(String name, String value) {}

  @override
  void incrementMetric(String name, [int value = 1]) {}
}

CarinaConfig _config({
  List<CarinaMigration> migrations = const [],
  List<CarinaDebugAction> Function(BuildContext context)? debugActions,
  List<Stream<void>> Function()? debugTriggers,
  Widget Function(BuildContext context, Widget child)? guidanceOverlay,
  CarinaThemeOverrides? themeOverrides,
  Future<void> Function()? onReady,
  Future<void> Function()? onResumed,
  VoidCallback? onDispose,
}) => CarinaConfig(
  appId: 'dev.madbunnies.test',
  appName: 'Test',
  slots: CarinaSlots(
    home: _home,
    splash: _splash,
    guidanceOverlay: guidanceOverlay,
  ),
  migrations: migrations,
  debugActions: debugActions,
  debugTriggers: debugTriggers,
  themeOverrides: themeOverrides,
  onReady: onReady,
  onResumed: onResumed,
  onDispose: onDispose,
);

MaterialApp _materialApp(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp));

/// Lets the splash floor's timer expire, so a test that never cared about the
/// gate does not end with one pending — which the binding treats as a leak.
Future<void> _drainSplashFloor(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pump();
}

/// Answers the native shake channel the shell always subscribes to, so a test
/// that lets real async run does not trip over a missing plugin.
void _mockShakeChannel() {
  const channel = MethodChannel('dev.madbunnies.test/shake');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(channel, (call) async => null);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  tearDown(() {
    ThemeModeNotifier.resetForTesting();
    LocaleNotifier.resetForTesting();
  });

  group('CarinaApp splash gate', () {
    testWidgets('shows the splash slot, then the home slot', (tester) async {
      await tester.pumpWidget(CarinaApp(config: _config()));

      expect(find.text('splash'), findsOneWidget);
      expect(find.text('home'), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(find.text('home'), findsOneWidget);
      expect(find.text('splash'), findsNothing);
    });

    testWidgets('waits for a slow onReady past the floor', (tester) async {
      final ready = Completer<void>();
      await tester.pumpWidget(
        CarinaApp(config: _config(onReady: () => ready.future)),
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('splash'), findsOneWidget);

      ready.complete();
      await tester.pump();
      await tester.pump();

      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('clears the splash when onReady throws', (tester) async {
      // Regression: the rejection used to sink the whole settle future, so a
      // failed database open left the user on a splash screen forever with no
      // surface to report it.
      await tester.pumpWidget(
        CarinaApp(
          config: _config(onReady: () async => throw StateError('no db')),
        ),
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(find.text('home'), findsOneWidget);
      expect(find.text('splash'), findsNothing);
    });

    testWidgets('stops the startup trace once, when the splash clears', (
      tester,
    ) async {
      final trace = _RecordingTrace();
      await tester.pumpWidget(
        CarinaApp(config: _config(), startupTrace: trace),
      );

      expect(trace.stops, 0);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      expect(trace.stops, 1);
    });
  });

  group('CarinaApp wiring', () {
    testWidgets('a theme-mode change rebuilds the app', (tester) async {
      await tester.pumpWidget(CarinaApp(config: _config()));
      expect(_materialApp(tester).themeMode, ThemeMode.system);

      await ThemeModeNotifier.instance.toggle(effectiveIsDark: false);
      await tester.pump();

      expect(_materialApp(tester).themeMode, ThemeMode.dark);
      await _drainSplashFloor(tester);
    });

    testWidgets('a locale override rebuilds the app', (tester) async {
      await tester.pumpWidget(CarinaApp(config: _config()));
      expect(_materialApp(tester).locale, isNull);

      LocaleNotifier.instance.setLocale(const Locale('de'));
      await tester.pump();

      expect(_materialApp(tester).locale, const Locale('de'));
      await _drainSplashFloor(tester);
    });

    testWidgets('theme overrides reach both themes', (tester) async {
      const brand = Color(0xFF00AA55);
      final overrides = CarinaThemeOverrides(
        lightColors: CarinaColorScheme.light.copyWith(primary: brand),
        darkColors: CarinaColorScheme.dark.copyWith(primary: brand),
      );

      await tester.pumpWidget(
        CarinaApp(config: _config(themeOverrides: overrides)),
      );

      expect(_materialApp(tester).theme?.colorScheme.primary, brand);
      expect(_materialApp(tester).darkTheme?.colorScheme.primary, brand);
      await _drainSplashFloor(tester);
    });

    testWidgets('resumed reaches onResumed', (tester) async {
      var resumes = 0;
      await tester.pumpWidget(
        CarinaApp(config: _config(onResumed: () async => resumes++)),
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(resumes, 1);
      await _drainSplashFloor(tester);
    });
  });

  group('CarinaApp overlays', () {
    testWidgets('no debug actions, no overlay', (tester) async {
      await tester.pumpWidget(CarinaApp(config: _config()));

      expect(find.byType(CarinaDebugOverlay), findsNothing);
      await _drainSplashFloor(tester);
    });

    testWidgets('debug actions mount the overlay over the slots', (
      tester,
    ) async {
      await tester.pumpWidget(
        CarinaApp(
          config: _config(
            debugActions: (context) => CarinaDebugActions.builtIn,
            guidanceOverlay: (context, child) => Column(
              children: [
                const Text('guidance'),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      );

      await _drainSplashFloor(tester);
      expect(find.byType(CarinaDebugOverlay), findsOneWidget);
      expect(find.text('guidance'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('guidance'),
          matching: find.byType(CarinaDebugOverlay),
        ),
        findsOneWidget,
      );
    });

    testWidgets('both config triggers reach the overlay the shell hosts', (
      tester,
    ) async {
      final shake = StreamController<void>.broadcast(sync: true);
      final simulator = StreamController<void>.broadcast(sync: true);
      addTearDown(shake.close);
      addTearDown(simulator.close);
      // The shell always subscribes to the native shake channel; without a
      // mock its `listen` call throws MissingPluginException the moment the
      // test lets real async run.
      _mockShakeChannel();

      await tester.pumpWidget(
        CarinaApp(
          config: _config(
            debugActions: (context) => CarinaDebugActions.builtIn,
            debugTriggers: () => [shake.stream, simulator.stream],
          ),
        ),
      );
      await _drainSplashFloor(tester);
      expect(find.text('DEV'), findsOneWidget);

      shake.add(null);
      await tester.pump();
      expect(
        find.text('DEV'),
        findsNothing,
        reason: 'the first config stream toggles the hosted overlay',
      );

      simulator.add(null);
      await tester.pump();
      expect(
        find.text('DEV'),
        findsNothing,
        reason: 'the 500 ms debounce is shared across both config streams',
      );

      // Real time, not pumped time: the debounce reads the wall clock.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)),
      );
      simulator.add(null);
      await tester.pump();
      expect(
        find.text('DEV'),
        findsOneWidget,
        reason: 'the second config stream reaches the same overlay',
      );
    });

    testWidgets('guidance waits for the splash to clear', (tester) async {
      await tester.pumpWidget(
        CarinaApp(
          config: _config(
            guidanceOverlay: (context, child) => Column(
              children: [
                const Text('guidance'),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      );

      expect(find.text('splash'), findsOneWidget);
      expect(
        find.text('guidance'),
        findsNothing,
        reason: 'a lesson cannot point at a screen that is not mounted yet',
      );

      await _drainSplashFloor(tester);

      expect(find.text('home'), findsOneWidget);
      expect(find.text('guidance'), findsOneWidget);
    });
  });

  group('CarinaApp migrations', () {
    testWidgets('run after the first frame past the splash, never before', (
      tester,
    ) async {
      final log = <String>[];
      await tester.pumpWidget(
        CarinaApp(
          config: _config(
            migrations: [
              CarinaMigration(id: 'first_v1', run: () async => log.add('ran')),
            ],
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));
      expect(log, isEmpty, reason: 'the splash is still up');

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(log, ['ran']);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('carina.migration.first_v1'), isTrue);
    });
  });

  group('CarinaApp teardown', () {
    testWidgets('a host onDispose runs when the shell goes, once', (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        CarinaApp(config: _config(onDispose: () => calls++)),
      );
      await _drainSplashFloor(tester);

      expect(calls, 0, reason: 'a mounted shell has torn nothing down');

      await tester.pumpWidget(const SizedBox.shrink());

      expect(calls, 1);
    });

    testWidgets('a config that supplies none tears down unchanged', (
      tester,
    ) async {
      await tester.pumpWidget(CarinaApp(config: _config()));
      await _drainSplashFloor(tester);

      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
      expect(find.byType(MaterialApp), findsNothing);
    });

    testWidgets('a shell torn down twice calls it once', (tester) async {
      var calls = 0;
      final config = _config(onDispose: () => calls++);
      final key = GlobalKey();
      await tester.pumpWidget(
        Center(
          child: CarinaApp(key: key, config: config),
        ),
      );
      await _drainSplashFloor(tester);
      final shell = tester.state<State<CarinaApp>>(find.byType(CarinaApp));

      // Moved, not torn down: deactivate/activate is the one lifecycle pair
      // that can run more than once for a single shell, so a hook hung there
      // fires on every move.
      await tester.pumpWidget(
        Center(
          child: Padding(
            padding: EdgeInsets.zero,
            child: CarinaApp(key: key, config: config),
          ),
        ),
      );

      expect(
        tester.state<State<CarinaApp>>(find.byType(CarinaApp)),
        same(shell),
        reason: 'the move kept one shell, so its teardown is still ahead',
      );
      expect(calls, 0, reason: 'a move is not a teardown');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const SizedBox.shrink());

      expect(calls, 1);
    });
  });
}
