import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shot_guard.dart';
import 'shot_locales.dart';
import 'shot_protocol.dart';
import 'shot_readiness.dart';
import 'shot_scene.dart';

/// Holds a finished screen still until the host has photographed it.
typedef ShotCaptureSink =
    Future<void> Function({required String locale, required String shot});

/// How a service extension is registered. `developer.registerExtension`
/// satisfies it; a suite passes a recorder.
typedef ShotExtensionRegistrar =
    void Function(String method, developer.ServiceExtensionHandler handler);

/// The device half of the capture handshake.
///
/// The host polls [poll] for a screen that is ready, photographs the device,
/// and answers [reportCaptured]. Everything the binding does in between is
/// the point: it keeps painting the finished screen, so a native platform
/// view is in the picture because the picture is taken of the device, not of
/// the Flutter layer.
class ShotCaptureHost {
  /// Registers the two extensions the host calls.
  ShotCaptureHost({
    required this.device,
    this.timeout = const Duration(seconds: 60),
    ShotExtensionRegistrar register = developer.registerExtension,
  }) {
    register(shotPollExtension, (method, parameters) async => _reply(poll()));
    register(
      shotDoneExtension,
      (method, parameters) async =>
          _reply(reportCaptured(error: parameters[shotErrorKey])),
    );
  }

  /// The profile key this capture was built for.
  final String device;

  /// How long a screen is held still before the run is failed.
  final Duration timeout;

  String? _locale;
  String? _shot;
  Completer<void>? _pending;
  bool _finished = false;

  /// What the host's poll is answered with.
  Map<String, Object?> poll() {
    if (_finished) return {shotStateKey: shotFinishedState};
    final shot = _shot;
    if (shot == null) return {shotStateKey: shotIdleState};
    return {
      shotStateKey: shotCaptureState,
      shotLocaleKey: _locale!,
      shotIdKey: shot,
      shotDeviceKey: device,
    };
  }

  /// Takes the host's answer for the capture in flight.
  ///
  /// [error] fails that capture — and with it the run — rather than letting a
  /// screenshot nobody took count as taken.
  Map<String, Object?> reportCaptured({String? error}) {
    final waiting = _pending;
    if (waiting == null || waiting.isCompleted) {
      return {shotOkKey: false, 'reason': 'no capture in flight'};
    }
    if (error == null) {
      waiting.complete();
    } else {
      waiting.completeError(StateError('host capture failed: $error'));
    }
    return {shotOkKey: true};
  }

  /// Parks [locale] and [shot] on the poll extension and waits for the host.
  Future<void> capture({required String locale, required String shot}) async {
    _locale = locale;
    _shot = shot;
    final done = _pending = Completer<void>();
    try {
      await done.future.timeout(
        timeout,
        onTimeout: () => throw StateError(
          'No host capture of $locale/$device/$shot within '
          '${timeout.inSeconds}s. Run the capture through `carina shots`, '
          'which starts the driver that answers.',
        ),
      );
    } finally {
      _locale = null;
      _shot = null;
      _pending = null;
    }
  }

  /// Tells the host's poll loop the run is over.
  void finish() => _finished = true;

  developer.ServiceExtensionResponse _reply(Map<String, Object?> body) =>
      developer.ServiceExtensionResponse.result(jsonEncode(body));
}

/// Captures every scene in every locale, holding each finished screen still
/// while the host photographs the device.
///
/// Call this from an app's `integration_test` entrypoint. The loop boots
/// nothing itself: [pumpApp] puts the app on screen and [beforeRun] leaves it
/// in the state every shot starts from. Everything app-shaped is a parameter,
/// which is why carina can own the loop without knowing the app.
///
/// [captureHost] is the handshake; leaving it null registers a real
/// [ShotCaptureHost], which is what an app wants and what a suite replaces.
Future<void> runShotCapture<F>({
  required WidgetTester tester,
  required String device,
  required List<ShotScene<F>> scenes,
  required List<CaptureLocale> locales,
  required F fixture,
  required Future<void> Function(WidgetTester tester) pumpApp,
  required void Function(Locale locale) applyLocale,
  required void Function(Map<String, dynamic> data) report,
  Future<void> Function(WidgetTester tester)? beforeRun,
  Future<void> Function(WidgetTester tester, CaptureLocale target)?
  beforeEachLocale,
  Future<void> Function(WidgetTester tester, F fixture)? resetBetweenShots,
  List<ShotGuard> guards = const [],
  ShotCaptureSink? captureHost,
}) async {
  if (scenes.isEmpty) {
    throw StateError(
      'no scene to capture on "$device": the contract lists none for it, or '
      '--shots narrowed them all away. A run that photographs nothing must '
      'not report success.',
    );
  }
  if (locales.isEmpty) {
    throw StateError('no locale to capture: --locales resolved to nothing');
  }

  final host = captureHost == null ? ShotCaptureHost(device: device) : null;
  final capture = captureHost ?? host!.capture;
  try {
    await pumpApp(tester);
    await tester.pumpAndSettle();
    await beforeRun?.call(tester);
    await tester.pumpAndSettle();

    final navigator = Navigator.of(
      tester.element(find.byType(Navigator).first),
      rootNavigator: true,
    );
    final captured = <String>[];

    for (final target in locales) {
      applyLocale(target.locale);
      await pumpUntilShotReady(
        tester,
        () =>
            Localizations.localeOf(
              tester.element(find.byType(Navigator).first),
            ) ==
            target.locale,
        description: 'the app to switch to ${target.locale}',
      );
      await tester.pumpAndSettle();
      await beforeEachLocale?.call(tester, target);

      for (final scene in scenes) {
        await resetBetweenShots?.call(tester, fixture);
        await tester.pumpAndSettle();
        expect(
          navigator.canPop(),
          isFalse,
          reason:
              '${scene.id}: a route was left open, so this shot would not '
              'start from the app root',
        );

        await scene.arrange(tester, fixture);
        await pumpUntilImagesReady(tester);
        await tester.pumpAndSettle();
        for (final guard in guards) {
          guard(tester, scene.id, target.locale.languageCode);
        }

        await capture(locale: target.code, shot: scene.id);
        captured.add('${target.code}/$device/${scene.id}');

        await scene.restore(tester);
        navigator.popUntil((route) => route.isFirst);
        await tester.pumpAndSettle();
      }
    }

    report(<String, dynamic>{
      'carina_shots': {
        'device': device,
        'locales': [for (final target in locales) target.code],
        'shots': captured,
      },
    });
  } finally {
    host?.finish();
  }
}
