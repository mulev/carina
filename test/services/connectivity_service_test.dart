import 'dart:async';

import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  group('ConnectivityService', () {
    test('singleton instance returns same instance', () {
      final instance1 = ConnectivityService.instance;
      final instance2 = ConnectivityService.instance;

      expect(instance1, same(instance2));
    });

    test('initializes with online state by default', () {
      final service = ConnectivityService.instance;

      expect(service.isOnline, true);
    });

    test('connectivityStream is not null', () {
      final service = ConnectivityService.instance;

      expect(service.connectivityStream, isNotNull);
      expect(service.connectivityStream, isA<Stream<bool>>());
    });

    test('connectivityStream remains usable after listeners cancel', () async {
      final service = ConnectivityService.forTesting(
        checkConnectivity: () async => [ConnectivityResult.wifi],
        connectivityChanges: Stream<List<ConnectivityResult>>.empty,
        hasInternetAccess: () async => true,
        statusChanges: Stream<InternetStatus>.empty,
        isForeground: () => true,
      );

      final first = service.connectivityStream.listen((_) {});
      await first.cancel();

      final second = service.connectivityStream.listen((_) {});
      await second.cancel();
      expect(service.connectivityStream, isA<Stream<bool>>());

      service.dispose();
    });

    group('initialize()', () {
      late StreamController<List<ConnectivityResult>> connectivityChanges;
      late StreamController<InternetStatus> statusChanges;
      late List<List<ConnectivityResult>> connectivityChecks;
      late int hasInternetAccessCalls;
      late bool hasInternetAccess;
      late ConnectivityService service;
      var disposed = false;

      setUp(() {
        connectivityChanges =
            StreamController<List<ConnectivityResult>>.broadcast();
        statusChanges = StreamController<InternetStatus>.broadcast();
        connectivityChecks = <List<ConnectivityResult>>[];
        hasInternetAccessCalls = 0;
        hasInternetAccess = true;
        disposed = false;

        service = ConnectivityService.forTesting(
          checkConnectivity: () async => connectivityChecks.removeAt(0),
          connectivityChanges: () => connectivityChanges.stream,
          hasInternetAccess: () async {
            hasInternetAccessCalls++;
            return hasInternetAccess;
          },
          statusChanges: () => statusChanges.stream,
          isForeground: () => true,
        );
      });

      tearDown(() async {
        if (!disposed) {
          service.dispose();
        }
        await connectivityChanges.close();
        await statusChanges.close();
      });

      test(
        'initializes online when network and internet are available',
        () async {
          connectivityChecks = [
            [ConnectivityResult.wifi],
          ];

          await service.initialize();

          expect(service.isOnline, isTrue);
          expect(hasInternetAccessCalls, 1);
        },
      );

      test('initializes offline when there is no network connection', () async {
        connectivityChecks = [
          [ConnectivityResult.none],
        ];

        await service.initialize();

        expect(service.isOnline, isFalse);
        expect(hasInternetAccessCalls, 0);
      });

      test('falls back offline when connectivity check throws', () async {
        final failingService = ConnectivityService.forTesting(
          checkConnectivity: () async => throw Exception('boom'),
          connectivityChanges: Stream<List<ConnectivityResult>>.empty,
          hasInternetAccess: () async => true,
          statusChanges: Stream<InternetStatus>.empty,
          isForeground: () => true,
        );

        await failingService.initialize();

        expect(failingService.isOnline, isFalse);
        failingService.dispose();
      });

      test(
        'connectivity changes emit only when state actually changes',
        () async {
          connectivityChecks = [
            [ConnectivityResult.wifi],
            [ConnectivityResult.none],
            [ConnectivityResult.none],
          ];
          final events = <bool>[];
          final subscription = service.connectivityStream.listen(events.add);

          await service.initialize();
          connectivityChanges.add([ConnectivityResult.none]);
          await pumpEventQueue();
          connectivityChanges.add([ConnectivityResult.none]);
          await pumpEventQueue();

          expect(events, [false]);
          expect(service.isOnline, isFalse);

          await subscription.cancel();
        },
      );

      test(
        'internet status updates cached state and emits transitions',
        () async {
          connectivityChecks = [
            [ConnectivityResult.none],
          ];
          final events = <bool>[];
          final subscription = service.connectivityStream.listen(events.add);

          await service.initialize();
          statusChanges.add(InternetStatus.connected);
          await pumpEventQueue();
          statusChanges.add(InternetStatus.connected);
          await pumpEventQueue();
          statusChanges.add(InternetStatus.disconnected);
          await pumpEventQueue();
          // The two-failure rule: one disconnected status is not evidence, so
          // the `false` is earned by the second consecutive one.
          statusChanges.add(InternetStatus.disconnected);
          await pumpEventQueue();

          expect(events, [true, false]);
          expect(service.isOnline, isFalse);

          await subscription.cancel();
        },
      );

      test(
        'dispose cancels subscriptions so later events do not update state',
        () async {
          connectivityChecks = [
            [ConnectivityResult.wifi],
            [ConnectivityResult.none],
          ];

          await service.initialize();
          service.dispose();
          disposed = true;

          connectivityChanges.add([ConnectivityResult.none]);
          statusChanges.add(InternetStatus.disconnected);
          await pumpEventQueue();

          expect(service.isOnline, isTrue);
        },
      );

      test('one unreachable sample alone does not publish offline', () async {
        connectivityChecks = [
          [ConnectivityResult.wifi],
        ];
        final events = <bool>[];
        final subscription = service.connectivityStream.listen(events.add);

        await service.initialize();
        statusChanges.add(InternetStatus.disconnected);
        await pumpEventQueue();

        // Two consecutive failures are required, so the first publishes
        // nothing. Lowering the threshold to 1 breaks this expectation.
        expect(events, isEmpty);
        expect(service.isOnline, isTrue);

        statusChanges.add(InternetStatus.disconnected);
        await pumpEventQueue();

        expect(events, [false]);

        await subscription.cancel();
      });
    });
  });

  group('reachability probe hosts', () {
    test('probes exactly one host', () {
      expect(ConnectivityService.probeCheckOptions, hasLength(1));
    });

    test('probes Cloudflare, not the package sample-data defaults', () {
      expect(
        ConnectivityService.probeCheckOptions.single.uri,
        Uri.parse('https://one.one.one.one'),
      );
    });

    test('keeps the package 3-second HEAD timeout', () {
      expect(
        ConnectivityService.probeCheckOptions.single.timeout,
        const Duration(seconds: 3),
      );
    });
  });
}
