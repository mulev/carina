import 'package:flutter/material.dart';

import 'theme_preference_service.dart';

/// Holds the app's current theme mode for whoever is listening.
///
/// A `MaterialApp` reads [mode] for `themeMode`; a settings row calls
/// [toggle]. Persistence is [ThemePreferenceService]'s job, not this one's.
class ThemeModeNotifier extends ChangeNotifier {
  ThemeModeNotifier._();

  static ThemeModeNotifier _instance = ThemeModeNotifier._();

  /// The app-wide notifier.
  static ThemeModeNotifier get instance => _instance;

  final _service = ThemePreferenceService();

  ThemeMode _mode = ThemeMode.system;

  /// The mode in force, [ThemeMode.system] until [initialize] says otherwise.
  ThemeMode get mode => _mode;

  /// Whether the user explicitly chose dark. `system` is not dark here — the
  /// device decides what `system` renders as, and only the caller can see that.
  bool get isDark => _mode == ThemeMode.dark;

  /// Loads the saved mode and tells listeners. Call once, at startup.
  Future<void> initialize() async {
    _mode = await _service.loadThemeMode();
    notifyListeners();
  }

  /// Flips to the other mode and saves it.
  ///
  /// [effectiveIsDark] is what the caller sees rendered — pass it when [mode]
  /// is [ThemeMode.system], where this object cannot know which way the device
  /// resolved it and would otherwise toggle the wrong way.
  Future<void> toggle({bool? effectiveIsDark}) async {
    final currentlyDark = effectiveIsDark ?? isDark;
    _mode = currentlyDark ? ThemeMode.light : ThemeMode.dark;
    await _service.saveThemeMode(_mode);
    notifyListeners();
  }

  /// Replaces the singleton with a pristine one. Tests only.
  @visibleForTesting
  static void resetForTesting() {
    _instance.dispose();
    _instance = ThemeModeNotifier._();
  }
}
