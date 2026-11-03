import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CarinaShadowScheme', () {
    test('copyWith overrides only the provided values', () {
      const customCard = [
        BoxShadow(
          color: Color(0xFF112233),
          blurRadius: 4,
          offset: Offset(1, 2),
        ),
      ];

      final result = CarinaShadowScheme.light.copyWith(card: customCard);

      expect(result.card, customCard);
      expect(result.elevated, CarinaShadowScheme.light.elevated);
    });

    test('copyWith preserves existing values when nothing is overridden', () {
      final result = CarinaShadowScheme.dark.copyWith();

      expect(result.card, CarinaShadowScheme.dark.card);
      expect(result.elevated, CarinaShadowScheme.dark.elevated);
    });

    test('lerp returns the receiver when the other scheme is null', () {
      final result = CarinaShadowScheme.light.lerp(null, 0.5);

      expect(result, same(CarinaShadowScheme.light));
    });

    test('lerp interpolates both shadow lists towards the other scheme', () {
      final result = CarinaShadowScheme.light.lerp(CarinaShadowScheme.dark, 1);

      expect(result.card, CarinaShadowScheme.dark.card);
      expect(result.elevated, CarinaShadowScheme.dark.elevated);
    });

    testWidgets('context extension returns the theme shadow scheme', (
      tester,
    ) async {
      late CarinaShadowScheme shadows;

      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.dark(),
          home: Builder(
            builder: (context) {
              shadows = context.carinaShadows;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(shadows, CarinaShadowScheme.dark);
    });

    testWidgets('throws a named StateError when the extension is missing', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => DecoratedBox(
              decoration: BoxDecoration(boxShadow: context.carinaShadows.card),
            ),
          ),
        ),
      );

      final error = tester.takeException();
      expect(error, isA<StateError>());
      expect((error as StateError).message, contains('CarinaShadowScheme'));
      expect(error.message, contains('CarinaTheme.light'));
    });

    testWidgets('returns the scheme registered by CarinaTheme.light', (
      tester,
    ) async {
      late CarinaShadowScheme resolved;

      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Builder(
            builder: (context) {
              resolved = context.carinaShadows;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(resolved.card, CarinaShadowScheme.light.card);
    });
  });
}
