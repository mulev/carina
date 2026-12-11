import 'dart:async';

import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  group('ConnectivityService lifecycle gate', () {
    late StreamController<List<ConnectivityResult>> connectivityChanges;
    late StreamController<InternetStatus> statusChanges;
    late List<ConnectivityResult> connectivityResults;
    late int checkConnectivityCalls;
    late int hasInternetAccessCalls;
    late bool hasInternetAccess;
    late bool foreground;
    late ConnectivityService service;
    late List<bool> events;
    late StreamSubscription<bool> subscription;

    setUp(() {
      connectivityChanges =
          StreamController<List<ConnectivityResult>>.broadcast();
      statusChanges = StreamController<InternetStatus>.broadcast();
      connectivityResults = [ConnectivityResult.wifi];
      checkConnectivityCalls = 0;
      hasInternetAccessCalls = 0;
      hasInternetAccess = true;
      foreground = true;

      service = ConnectivityService.forTesting(
        checkConnectivity: () async {
          checkConnectivityCalls++;
          return connectivityResults;
        },
        connectivityChanges: () => connectivityChanges.stream,
        hasInternetAccess: () async {
          hasInternetAccessCalls++;
          return hasInternetAccess;
        },
        statusChanges: () => statusChanges.stream,
        isForeground: () => foreground,
      );

      events = <bool>[];
      subscription = service.connectivityStream.listen(events.add);
    });

    tearDown(() async {
      await subscription.cancel();
      service.dispose();
      await connectivityChanges.close();
      await statusChanges.close();
    });

    /// Fires one connectivity event and drains whatever the listener starts.
    Future<void> emitConnectivityEvent() async {
      connectivityChanges.add(connectivityResults);
      await pumpEventQueue();
    }

    test('a connectivity event while not foreground issues no probe', () async {
      await service.initialize();
      expect(checkConnectivityCalls, 1);
      expect(hasInternetAccessCalls, 1);

      foreground = false;
      connectivityResults = [ConnectivityResult.none];
      await emitConnectivityEvent();

      // Not "the answer was discarded" — the probe was never issued, so both
      // call counts are still at the startup baseline even though the next
      // check would have reported no network at all.
      expect(checkConnectivityCalls, 1);
      expect(hasInternetAccessCalls, 1);
      expect(service.isOnline, isTrue);
    });

    test(
      'a disconnected status while not foreground publishes nothing',
      () async {
        await service.initialize();

        foreground = false;
        statusChanges.add(InternetStatus.disconnected);
        await pumpEventQueue();

        expect(events, isEmpty);
        expect(service.isOnline, isTrue);
      },
    );

    test('no network while foreground publishes false immediately', () async {
      await service.initialize();

      connectivityResults = [ConnectivityResult.none];
      await emitConnectivityEvent();

      expect(events, [false]);
      expect(service.isOnline, isFalse);
    });

    test('one unreachable result while foreground publishes nothing', () async {
      await service.initialize();

      hasInternetAccess = false;
      await emitConnectivityEvent();

      expect(events, isEmpty);
      expect(service.isOnline, isTrue);
    });

    test('the second consecutive unreachable result publishes false', () async {
      await service.initialize();

      hasInternetAccess = false;
      await emitConnectivityEvent();
      await emitConnectivityEvent();

      expect(events, [false]);
      expect(service.isOnline, isFalse);
    });

    test('a success between two failures resets the counter', () async {
      await service.initialize();

      hasInternetAccess = false;
      await emitConnectivityEvent();
      expect(events, isEmpty);

      // A success publishes nothing here — the state was already true — but it
      // does clear the failure count.
      hasInternetAccess = true;
      await emitConnectivityEvent();
      expect(events, isEmpty);

      // So this failure is the first of a new run, not the second of the old.
      hasInternetAccess = false;
      await emitConnectivityEvent();
      expect(events, isEmpty);
      expect(service.isOnline, isTrue);
    });

    test(
      'canUseNetwork is false while backgrounded on a live network',
      () async {
        await service.initialize();
        foreground = false;

        expect(service.isOnline, isTrue);
        expect(service.isForeground, isFalse);
        expect(service.canUseNetwork, isFalse);
      },
    );

    test('canUseNetwork is true while foreground and online', () async {
      await service.initialize();

      expect(service.isOnline, isTrue);
      expect(service.isForeground, isTrue);
      expect(service.canUseNetwork, isTrue);
    });
  });

  group('ConnectivityService foreground recovery', () {
    late StreamController<List<ConnectivityResult>> connectivityChanges;
    late StreamController<InternetStatus> statusChanges;
    late List<ConnectivityResult> connectivityResults;
    late bool hasInternetAccess;
    late bool foreground;
    late Completer<bool>? gateProbe;
    late ConnectivityService service;
    late List<bool> events;
    late List<bool> networkEvents;
    late StreamSubscription<bool> subscription;
    late StreamSubscription<bool> networkSubscription;

    setUp(() {
      connectivityChanges =
          StreamController<List<ConnectivityResult>>.broadcast();
      statusChanges = StreamController<InternetStatus>.broadcast();
      connectivityResults = [ConnectivityResult.wifi];
      hasInternetAccess = true;
      foreground = true;
      gateProbe = null;

      service = ConnectivityService.forTesting(
        checkConnectivity: () async => connectivityResults,
        connectivityChanges: () => connectivityChanges.stream,
        hasInternetAccess: () async {
          // A probe the test can hold open, to model the multi-second window
          // between the gate check and the result.
          final held = gateProbe;
          if (held != null) return held.future;
          return hasInternetAccess;
        },
        statusChanges: () => statusChanges.stream,
        isForeground: () => foreground,
      );

      events = <bool>[];
      networkEvents = <bool>[];
      subscription = service.connectivityStream.listen(events.add);
      networkSubscription = service.canUseNetworkStream.listen(
        networkEvents.add,
      );
    });

    tearDown(() async {
      await subscription.cancel();
      await networkSubscription.cancel();
      service.dispose();
      await connectivityChanges.close();
      await statusChanges.close();
    });

    test(
      'a status edge dropped while backgrounded is recovered on resume',
      () async {
        await service.initialize();
        expect(service.isOnline, isTrue);

        // The device goes offline while the app is backgrounded. The checker
        // emits `disconnected` once, our gate discards it, and the checker's
        // own `_lastStatus` advances — so it will never emit that edge again.
        foreground = false;
        hasInternetAccess = false;
        statusChanges.add(InternetStatus.disconnected);
        await pumpEventQueue();
        expect(
          events,
          isEmpty,
          reason: 'a backgrounded probe must not publish',
        );

        // Coming back to the foreground has to re-read the network itself.
        foreground = true;
        await service.resample();
        await service.resample();
        await pumpEventQueue();

        expect(events, [false]);
        expect(service.isOnline, isFalse);
      },
    );

    test('a background gap restarts the consecutive-failure count', () async {
      await service.initialize();

      hasInternetAccess = false;
      connectivityChanges.add(connectivityResults);
      await pumpEventQueue();
      expect(events, isEmpty);

      // The app pauses and comes back. The failure from before the gap is not
      // corroboration for the one after it, so this is a fresh first failure.
      service.handlePause();
      await service.resample();

      expect(events, isEmpty);
      expect(service.isOnline, isTrue);
    });

    test('a probe that resolves after backgrounding is discarded', () async {
      await service.initialize();

      // Gate open when the event arrives, closed by the time the probe answers.
      gateProbe = Completer<bool>();
      connectivityChanges.add(connectivityResults);
      await pumpEventQueue();
      foreground = false;
      gateProbe!.complete(false);
      await pumpEventQueue();

      expect(events, isEmpty);

      // The discarded result must not have counted: back in the foreground, one
      // fresh failure is still only the first of a pair.
      gateProbe = null;
      foreground = true;
      hasInternetAccess = false;
      connectivityChanges.add(connectivityResults);
      await pumpEventQueue();

      expect(events, isEmpty);
      expect(service.isOnline, isTrue);
    });

    test('canUseNetworkStream emits the foreground transitions', () async {
      await service.initialize();
      networkEvents.clear();

      service.handlePause();
      await pumpEventQueue();
      expect(networkEvents, [false]);

      await service.resample();
      await pumpEventQueue();
      expect(networkEvents, [false, true]);

      // An unchanged value is not re-emitted.
      await service.resample();
      await pumpEventQueue();
      expect(networkEvents, [false, true]);
    });

    test('canUseNetworkStream emits when isOnline itself changes', () async {
      await service.initialize();
      networkEvents.clear();

      connectivityResults = [ConnectivityResult.none];
      connectivityChanges.add(connectivityResults);
      await pumpEventQueue();

      expect(events, [false]);
      expect(networkEvents, [false]);
    });
  });
}
