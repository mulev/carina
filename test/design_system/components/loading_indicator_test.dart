import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/carina_test_app.dart';

void main() {
  group('CarinaLoadingIndicator', () {
    testWidgets('defaults to a 20pt box with a 2pt stroke', (tester) async {
      await pumpCarinaApp(tester, child: const CarinaLoadingIndicator());

      expect(
        tester.getSize(find.byType(CarinaLoadingIndicator)),
        const Size(20, 20),
      );
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .strokeWidth,
        2,
      );
    });

    testWidgets('takes the size and stroke a caller asks for', (tester) async {
      await pumpCarinaApp(
        tester,
        child: const CarinaLoadingIndicator(size: 36, strokeWidth: 4),
      );

      expect(
        tester.getSize(find.byType(CarinaLoadingIndicator)),
        const Size(36, 36),
      );
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .strokeWidth,
        4,
      );
    });

    testWidgets('spins in the primary colour unless given one', (tester) async {
      await pumpCarinaApp(tester, child: const CarinaLoadingIndicator());

      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.valueColor?.value, CarinaColorScheme.light.primary);
    });

    testWidgets('takes an explicit colour over the primary', (tester) async {
      await pumpCarinaApp(
        tester,
        child: const CarinaLoadingIndicator(color: Color(0xFF00FF00)),
      );

      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .valueColor
            ?.value,
        const Color(0xFF00FF00),
      );
    });
  });
}
