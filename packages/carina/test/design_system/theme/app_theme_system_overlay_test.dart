import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaTheme systemOverlayStyle (edge-to-edge)', () {
    // Guards the Phase 2 change: the app bar's overlay style must set every
    // system-bar surface transparent so Android renders edge-to-edge and the
    // bars stay transparent (on API < 35 the engine still applies its deprecated
    // colour setters, but now with these transparent values). Before the change
    // the themes used the SystemUiOverlayStyle.dark/.light presets, which leave
    // statusBarColor null, paint systemNavigationBarColor opaque black with a
    // null divider, and (for the light theme) give the nav bar light icons
    // where a light background needs dark ones.

    test('light theme uses transparent bars with dark icons', () {
      final overlay = CarinaTheme.light().appBarTheme.systemOverlayStyle!;
      expect(overlay.statusBarColor, Colors.transparent);
      expect(overlay.systemNavigationBarColor, Colors.transparent);
      expect(overlay.systemNavigationBarDividerColor, Colors.transparent);
      expect(overlay.statusBarIconBrightness, Brightness.dark);
      expect(overlay.systemNavigationBarIconBrightness, Brightness.dark);
      expect(overlay.statusBarBrightness, Brightness.light);
    });

    test('dark theme uses transparent bars with light icons', () {
      final overlay = CarinaTheme.dark().appBarTheme.systemOverlayStyle!;
      expect(overlay.statusBarColor, Colors.transparent);
      expect(overlay.systemNavigationBarColor, Colors.transparent);
      expect(overlay.systemNavigationBarDividerColor, Colors.transparent);
      expect(overlay.statusBarIconBrightness, Brightness.light);
      expect(overlay.systemNavigationBarIconBrightness, Brightness.light);
      expect(overlay.statusBarBrightness, Brightness.dark);
    });
  });
}
