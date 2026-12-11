import 'package:carina/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaSpacing', () {
    test('xs equals 4', () {
      expect(CarinaSpacing.xs, 4);
    });

    test('sm equals 8', () {
      expect(CarinaSpacing.sm, 8);
    });

    test('md equals 12', () {
      expect(CarinaSpacing.md, 12);
    });

    test('lg equals 16', () {
      expect(CarinaSpacing.lg, 16);
    });

    test('xl equals 20', () {
      expect(CarinaSpacing.xl, 20);
    });

    test('xxl equals 24', () {
      expect(CarinaSpacing.xxl, 24);
    });

    test('minTouchTarget equals 44', () {
      expect(CarinaSpacing.minTouchTarget, 44);
    });

    test('progressBar equals 3', () {
      expect(CarinaSpacing.progressBar, 3);
    });
  });
}
