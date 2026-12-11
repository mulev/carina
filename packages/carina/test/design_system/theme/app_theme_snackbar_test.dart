import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaTheme snackBarTheme', () {
    test('light theme configures floating behavior', () {
      final theme = CarinaTheme.light();
      expect(theme.snackBarTheme.behavior, SnackBarBehavior.floating);
    });

    test('light theme uses secondaryBackground', () {
      final theme = CarinaTheme.light();
      expect(
        theme.snackBarTheme.backgroundColor,
        CarinaColorScheme.light.secondaryBackground,
      );
    });

    test('dark theme uses dark secondaryBackground', () {
      final theme = CarinaTheme.dark();
      expect(
        theme.snackBarTheme.backgroundColor,
        CarinaColorScheme.dark.secondaryBackground,
      );
    });

    test('light theme uses primary for action text', () {
      final theme = CarinaTheme.light();
      expect(
        theme.snackBarTheme.actionTextColor,
        CarinaColorScheme.light.primary,
      );
    });

    test('shape has CarinaRadii.lg border radius', () {
      final theme = CarinaTheme.light();
      final shape = theme.snackBarTheme.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, CarinaRadii.lgAll);
    });

    test('does not set insetPadding — margin is set per-SnackBar', () {
      final theme = CarinaTheme.light();
      expect(theme.snackBarTheme.insetPadding, isNull);
    });
  });
}
