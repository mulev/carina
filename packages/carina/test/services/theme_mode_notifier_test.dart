import 'package:carina/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeModeNotifier.resetForTesting();
  });

  tearDown(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });

  group('ThemeModeNotifier', () {
    group('initial state', () {
      test('initial mode is ThemeMode.system', () {
        expect(ThemeModeNotifier.instance.mode, ThemeMode.system);
      });

      test('isDark is false initially', () {
        expect(ThemeModeNotifier.instance.isDark, isFalse);
      });
    });

    group('initialize', () {
      test('loads saved dark preference', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_theme_mode', 'dark');

        await ThemeModeNotifier.instance.initialize();

        expect(ThemeModeNotifier.instance.mode, ThemeMode.dark);
      });

      test('loads saved light preference', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_theme_mode', 'light');

        await ThemeModeNotifier.instance.initialize();

        expect(ThemeModeNotifier.instance.mode, ThemeMode.light);
      });

      test('defaults to system when no preference saved', () async {
        await ThemeModeNotifier.instance.initialize();

        expect(ThemeModeNotifier.instance.mode, ThemeMode.system);
      });

      test('fires notifyListeners after initialize', () async {
        var calls = 0;
        ThemeModeNotifier.instance.addListener(() => calls++);

        await ThemeModeNotifier.instance.initialize();

        expect(calls, greaterThan(0));
      });
    });

    group('toggle', () {
      test('toggles from light to dark', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_theme_mode', 'light');
        await ThemeModeNotifier.instance.initialize();

        await ThemeModeNotifier.instance.toggle();

        expect(ThemeModeNotifier.instance.mode, ThemeMode.dark);
      });

      test('toggles from dark to light', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_theme_mode', 'dark');
        await ThemeModeNotifier.instance.initialize();

        await ThemeModeNotifier.instance.toggle();

        expect(ThemeModeNotifier.instance.mode, ThemeMode.light);
      });

      test('toggles from system to dark (system treated as light)', () async {
        // system = not dark, so toggle goes to dark
        await ThemeModeNotifier.instance.initialize();
        expect(ThemeModeNotifier.instance.mode, ThemeMode.system);

        await ThemeModeNotifier.instance.toggle();

        expect(ThemeModeNotifier.instance.mode, ThemeMode.dark);
      });

      test('persists dark after toggle from light', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_theme_mode', 'light');
        await ThemeModeNotifier.instance.initialize();

        await ThemeModeNotifier.instance.toggle();

        expect(prefs.getString('app_theme_mode'), 'dark');
      });

      test('persists light after toggle from dark', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_theme_mode', 'dark');
        await ThemeModeNotifier.instance.initialize();

        await ThemeModeNotifier.instance.toggle();

        expect(prefs.getString('app_theme_mode'), 'light');
      });

      test('fires notifyListeners on toggle', () async {
        await ThemeModeNotifier.instance.initialize();

        var calls = 0;
        ThemeModeNotifier.instance.addListener(() => calls++);

        await ThemeModeNotifier.instance.toggle();

        expect(calls, greaterThan(0));
      });
    });

    group('toggle with effectiveIsDark', () {
      test(
        'toggles to light when effectiveIsDark:true and mode is system',
        () async {
          // First install: no saved pref → ThemeMode.system
          await ThemeModeNotifier.instance.initialize();
          expect(ThemeModeNotifier.instance.mode, ThemeMode.system);

          // Device is dark → caller passes effectiveIsDark: true
          await ThemeModeNotifier.instance.toggle(effectiveIsDark: true);

          expect(ThemeModeNotifier.instance.mode, ThemeMode.light);
        },
      );

      test(
        'toggles to dark when effectiveIsDark:false and mode is system',
        () async {
          await ThemeModeNotifier.instance.initialize();

          await ThemeModeNotifier.instance.toggle(effectiveIsDark: false);

          expect(ThemeModeNotifier.instance.mode, ThemeMode.dark);
        },
      );

      test(
        'null effectiveIsDark falls back to isDark (existing behaviour)',
        () async {
          // mode == system, isDark == false → toggle sets dark
          await ThemeModeNotifier.instance.initialize();

          await ThemeModeNotifier.instance.toggle();

          expect(ThemeModeNotifier.instance.mode, ThemeMode.dark);
        },
      );

      test(
        'persists light when toggled from system-dark via effectiveIsDark',
        () async {
          await ThemeModeNotifier.instance.initialize();

          await ThemeModeNotifier.instance.toggle(effectiveIsDark: true);

          final prefs = await SharedPreferences.getInstance();
          expect(prefs.getString('app_theme_mode'), 'light');
        },
      );
    });

    group('isDark', () {
      test('isDark is true only when mode is ThemeMode.dark', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_theme_mode', 'dark');
        await ThemeModeNotifier.instance.initialize();

        expect(ThemeModeNotifier.instance.isDark, isTrue);
      });

      test('isDark is false when mode is ThemeMode.light', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_theme_mode', 'light');
        await ThemeModeNotifier.instance.initialize();

        expect(ThemeModeNotifier.instance.isDark, isFalse);
      });

      test('isDark is false when mode is ThemeMode.system', () async {
        await ThemeModeNotifier.instance.initialize();

        expect(ThemeModeNotifier.instance.isDark, isFalse);
      });
    });
  });
}
