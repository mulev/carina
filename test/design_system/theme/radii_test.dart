import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaRadii scale', () {
    test('xs equals 4', () {
      expect(CarinaRadii.xs, 4);
    });

    test('sm equals 8', () {
      expect(CarinaRadii.sm, 8);
    });

    test('md equals 10', () {
      expect(CarinaRadii.md, 10);
    });

    test('lg equals 12', () {
      expect(CarinaRadii.lg, 12);
    });

    test('xl equals 16', () {
      expect(CarinaRadii.xl, 16);
    });
  });

  group('CarinaRadii all-corner helpers', () {
    test('each one rounds every corner at its own scalar', () {
      expect(CarinaRadii.xsAll, BorderRadius.circular(CarinaRadii.xs));
      expect(CarinaRadii.smAll, BorderRadius.circular(CarinaRadii.sm));
      expect(CarinaRadii.mdAll, BorderRadius.circular(CarinaRadii.md));
      expect(CarinaRadii.lgAll, BorderRadius.circular(CarinaRadii.lg));
      expect(CarinaRadii.xlAll, BorderRadius.circular(CarinaRadii.xl));
    });
  });

  group('CarinaRadii partial helpers', () {
    test('mdTop rounds only the top corners, at md', () {
      expect(CarinaRadii.mdTop.topLeft, const Radius.circular(CarinaRadii.md));
      expect(CarinaRadii.mdTop.topRight, const Radius.circular(CarinaRadii.md));
      expect(CarinaRadii.mdTop.bottomLeft, Radius.zero);
      expect(CarinaRadii.mdTop.bottomRight, Radius.zero);
    });

    test('mdBottom rounds only the bottom corners, at md', () {
      expect(
        CarinaRadii.mdBottom.bottomLeft,
        const Radius.circular(CarinaRadii.md),
      );
      expect(
        CarinaRadii.mdBottom.bottomRight,
        const Radius.circular(CarinaRadii.md),
      );
      expect(CarinaRadii.mdBottom.topLeft, Radius.zero);
      expect(CarinaRadii.mdBottom.topRight, Radius.zero);
    });
  });
}
