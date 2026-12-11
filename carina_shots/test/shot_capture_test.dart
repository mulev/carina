import 'package:carina_shots/carina_shots.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/stub_app.dart';

/// The capture loop's inputs, with every seam recorded.
class _Harness {
  _Harness(this.scenes);

  final List<String> scenes;
  final ValueNotifier<Locale> locale = ValueNotifier(const Locale('en'));
  final List<String> arranged = [];
  final List<String> captured = [];
  final List<String> resets = [];
  final List<String> localeSteps = [];
  int runs = 0;
  Map<String, dynamic>? report;

  List<ShotScene<String>> get sceneList => [
    for (final id in scenes)
      ShotScene<String>(
        id: id,
        arrange: (tester, fixture) async => arranged.add(id),
        restore: (tester) async {},
      ),
  ];

  Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
    ValueListenableBuilder<Locale>(
      valueListenable: locale,
      builder: (context, value, child) => StubApp(
        locale: value,
        home: const Center(child: Text('home')),
      ),
    ),
  );

  Future<void> capture({required String locale, required String shot}) async =>
      captured.add('$locale/$shot');

  Future<void> run(
    WidgetTester tester, {
    List<CaptureLocale> locales = const [
      (code: 'en', locale: Locale('en')),
      (code: 'de', locale: Locale('de')),
    ],
    List<ShotGuard> guards = const [],
    Future<void> Function(WidgetTester, String)? resetBetweenShots,
  }) => runShotCapture<String>(
    tester: tester,
    device: 'iphone',
    scenes: sceneList,
    locales: locales,
    fixture: 'fixture',
    pumpApp: pumpApp,
    applyLocale: (value) => locale.value = value,
    report: (data) => report = data,
    beforeRun: (tester) async => runs++,
    beforeEachLocale: (tester, target) async => localeSteps.add(target.code),
    resetBetweenShots:
        resetBetweenShots ?? (tester, fixture) async => resets.add(fixture),
    guards: guards,
    captureHost: capture,
  );
}

void main() {
  group('runShotCapture', () {
    testWidgets('visits every locale, then every scene in contract order', (
      tester,
    ) async {
      final harness = _Harness(['S01', 'S02']);
      addTearDown(harness.locale.dispose);

      await harness.run(tester);

      expect(harness.captured, ['en/S01', 'en/S02', 'de/S01', 'de/S02']);
      expect(harness.arranged, ['S01', 'S02', 'S01', 'S02']);
    });

    testWidgets('runs each seam exactly as often as its scope', (tester) async {
      final harness = _Harness(['S01', 'S02']);
      addTearDown(harness.locale.dispose);

      await harness.run(tester);

      expect(harness.runs, 1);
      expect(harness.localeSteps, ['en', 'de']);
      expect(harness.resets, hasLength(4));
    });

    testWidgets('reports the device, the locales and every capture', (
      tester,
    ) async {
      final harness = _Harness(['S01']);
      addTearDown(harness.locale.dispose);

      await harness.run(tester);

      expect(harness.report, {
        'carina_shots': {
          'device': 'iphone',
          'locales': ['en', 'de'],
          'shots': ['en/iphone/S01', 'de/iphone/S01'],
        },
      });
    });

    testWidgets('fails the shot a route was left open before', (tester) async {
      final harness = _Harness(['S01', 'S02']);
      addTearDown(harness.locale.dispose);

      Object? thrown;
      try {
        await harness.run(
          tester,
          resetBetweenShots: (tester, fixture) async {
            if (harness.captured.isNotEmpty && harness.resets.isEmpty) {
              harness.resets.add('pushed');
              tester
                  .state<NavigatorState>(find.byType(Navigator).first)
                  .push<void>(
                    PageRouteBuilder<void>(
                      pageBuilder: (context, animation, secondary) =>
                          const SizedBox(),
                    ),
                  );
            }
          },
        );
      } on TestFailure catch (failure) {
        thrown = failure;
      }

      expect(
        thrown,
        isA<TestFailure>().having(
          (failure) => failure.message,
          'message',
          contains('S02'),
        ),
      );
    });

    testWidgets('a throwing guard aborts the run and nothing is reported', (
      tester,
    ) async {
      final harness = _Harness(['S01']);
      addTearDown(harness.locale.dispose);

      Object? thrown;
      try {
        await harness.run(
          tester,
          guards: [(tester, shotId, languageCode) => throw StateError(shotId)],
        );
      } on StateError catch (error) {
        thrown = error;
      }

      expect(thrown, isA<StateError>());
      expect(harness.report, isNull);
      expect(harness.captured, isEmpty);
    });

    testWidgets('refuses a run with no scene rather than reporting none', (
      tester,
    ) async {
      final harness = _Harness([]);
      addTearDown(harness.locale.dispose);

      Object? thrown;
      try {
        await harness.run(tester);
      } on StateError catch (error) {
        thrown = error;
      }

      expect(thrown, isA<StateError>());
    });

    testWidgets('refuses a run with no locale', (tester) async {
      final harness = _Harness(['S01']);
      addTearDown(harness.locale.dispose);

      Object? thrown;
      try {
        await harness.run(tester, locales: const []);
      } on StateError catch (error) {
        thrown = error;
      }

      expect(thrown, isA<StateError>());
    });
  });

  group('ShotCaptureHost', () {
    ShotCaptureHost host({Duration? timeout}) => ShotCaptureHost(
      device: 'iphone',
      timeout: timeout ?? const Duration(seconds: 60),
      register: (method, handler) {},
    );

    test('polls idle until a capture is pending', () {
      expect(host().poll(), {shotStateKey: shotIdleState});
    });

    test('polls the pending shot while the screen is held still', () async {
      final subject = host();
      final pending = subject.capture(locale: 'pt-br', shot: 'S03');

      expect(subject.poll(), {
        shotStateKey: shotCaptureState,
        shotLocaleKey: 'pt-br',
        shotIdKey: 'S03',
        shotDeviceKey: 'iphone',
      });

      subject.reportCaptured();
      await pending;
      expect(subject.poll(), {shotStateKey: shotIdleState});
    });

    test('a host error fails the capture it was answering', () async {
      final subject = host();
      final pending = subject.capture(locale: 'en', shot: 'S01');

      subject.reportCaptured(error: 'adb exited 1');

      await expectLater(pending, throwsStateError);
    });

    test('an answer with no capture in flight is refused', () {
      expect(host().reportCaptured(), containsPair('ok', false));
    });

    test('a host that never answers fails with the re-run command', () async {
      await expectLater(
        host(
          timeout: const Duration(milliseconds: 20),
        ).capture(locale: 'en', shot: 'S01'),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            allOf(contains('carina shots'), contains('en/iphone/S01')),
          ),
        ),
      );
    });

    test('finish lets the host driver stop polling', () {
      final subject = host()..finish();

      expect(subject.poll(), {shotStateKey: shotFinishedState});
    });
  });
}
