import 'package:carina/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemePreferenceService', () {
    late ThemePreferenceService service;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      service = ThemePreferenceService();
    });

    tearDown(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    });

    group('loadThemeMode', () {
      test('returns ThemeMode.system when nothing saved', () async {
        final mode = await service.loadThemeMode();
        expect(mode, ThemeMode.system);
      });

      test('returns ThemeMode.dark after saving dark', () async {
        await service.saveThemeMode(ThemeMode.dark);
        final mode = await service.loadThemeMode();
        expect(mode, ThemeMode.dark);
      });

      test('returns ThemeMode.light after saving light', () async {
        await service.saveThemeMode(ThemeMode.light);
        final mode = await service.loadThemeMode();
        expect(mode, ThemeMode.light);
      });

      test('returns ThemeMode.system for unknown saved value', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_theme_mode', 'invalid');
        final mode = await service.loadThemeMode();
        expect(mode, ThemeMode.system);
      });
    });

    group('saveThemeMode', () {
      test('saves dark as "dark" string', () async {
        await service.saveThemeMode(ThemeMode.dark);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('app_theme_mode'), 'dark');
      });

      test('saves light as "light" string', () async {
        await service.saveThemeMode(ThemeMode.light);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('app_theme_mode'), 'light');
      });

      test('overwrites previous value', () async {
        await service.saveThemeMode(ThemeMode.dark);
        await service.saveThemeMode(ThemeMode.light);
        final mode = await service.loadThemeMode();
        expect(mode, ThemeMode.light);
      });
    });
  });
}
