import 'package:carina/carina.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _home(BuildContext context) => const SizedBox();

void main() {
  group('CarinaConfig', () {
    test('is a compile-time constant with only the required arguments', () {
      const config = CarinaConfig(
        appId: 'dev.madbunnies.fablum',
        appName: 'Fablum',
        slots: CarinaSlots(home: _home),
      );

      expect(config.appId, 'dev.madbunnies.fablum');
      expect(config.appName, 'Fablum');
      expect(identical(config.slots.home, _home), isTrue);
    });

    test('shakeChannel defaults to <appId>/shake', () {
      const config = CarinaConfig(
        appId: 'dev.madbunnies.komiro',
        appName: 'Komiro',
        slots: CarinaSlots(home: _home),
      );

      expect(config.shakeChannel, 'dev.madbunnies.komiro/shake');
    });

    test('shakeChannelName overrides the derived channel', () {
      const config = CarinaConfig(
        appId: 'dev.madbunnies.komiro',
        appName: 'Komiro',
        slots: CarinaSlots(home: _home),
        shakeChannelName: 'dev.madbunnies.komiro/debug_shake',
      );

      expect(config.shakeChannel, 'dev.madbunnies.komiro/debug_shake');
    });

    test('every optional subsystem is absent until the app supplies it', () {
      const config = CarinaConfig(
        appId: 'dev.madbunnies.fablum',
        appName: 'Fablum',
        slots: CarinaSlots(home: _home),
      );

      expect(config.services, isEmpty);
      expect(config.migrations, isEmpty);
      expect(config.themeOverrides, isNull);
      expect(config.supportedLocales, isNull);
      expect(config.localizationsDelegates, isNull);
      expect(config.debugActions, isNull);
      expect(config.createBinding, isNull);
      expect(config.onReady, isNull);
      expect(config.onResumed, isNull);
    });

    test('the splash floor is 2 s and the orientation lock is on', () {
      const config = CarinaConfig(
        appId: 'dev.madbunnies.fablum',
        appName: 'Fablum',
        slots: CarinaSlots(home: _home),
      );

      expect(config.splashMinimumDuration, const Duration(seconds: 2));
      expect(config.lockOrientation, isTrue);
    });
  });
}
