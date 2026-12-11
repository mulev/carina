import 'package:flutter/material.dart';

/// Holds an in-memory locale override for whoever is listening.
///
/// A `MaterialApp` reads [locale]: non-null means "render in this language
/// instead of the device's". Nothing is persisted, so the override lasts until
/// the app restarts — which is what a language picker in a debug overlay, or a
/// preview in settings, wants.
class LocaleNotifier extends ChangeNotifier {
  LocaleNotifier._();

  static LocaleNotifier _instance = LocaleNotifier._();

  /// The app-wide notifier.
  static LocaleNotifier get instance => _instance;

  Locale? _locale;

  /// The overridden locale, or null for the device default.
  Locale? get locale => _locale;

  /// Sets the override. Pass null to hand the choice back to the device.
  void setLocale(Locale? locale) {
    if (_locale == locale) return;
    _locale = locale;
    notifyListeners();
  }

  /// Replaces the singleton with a pristine one. Tests only.
  @visibleForTesting
  static void resetForTesting() {
    _instance.dispose();
    _instance = LocaleNotifier._();
  }
}
