import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the chosen theme mode in shared preferences.
///
/// Holds no state of its own: every call reads or writes the one key, so two
/// instances can never disagree about what the user chose.
class ThemePreferenceService {
  /// The preferences key. Deliberately unprefixed and domain-neutral: fablum
  /// and komiro already write this key, and renaming it would silently reset
  /// the saved theme of every user the moment those apps move onto carina.
  static const _key = 'app_theme_mode';

  /// The saved mode, or [ThemeMode.system] when nothing readable is stored.
  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return switch (prefs.getString(_key)) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };
  }

  /// Stores [mode] as the user's explicit choice.
  ///
  /// Only `dark` and `light` are ever written — [ThemeMode.system] is the
  /// absence of a choice, which is what an unset key already means.
  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode == ThemeMode.dark ? 'dark' : 'light');
  }
}
