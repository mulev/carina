// No upstream test to port: fablum's progress is a Readium `Locator` plus a
// derived fraction, and the normalisation rule lives in its node mapper
// (`test/features/car/car_node_mapper_test.dart`, "non-finite progress is
// treated as no progress"). Carina moves that rule into the value, so the rule
// is tested where it now lives.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps a fraction already inside the range', () {
    expect(ItemProgress(fraction: 0.42).fraction, 0.42);
  });

  test('treats a non-finite fraction as no progress', () {
    for (final value in [double.nan, double.infinity, -double.infinity]) {
      expect(ItemProgress(fraction: value).fraction, 0.0);
    }
  });

  test('clamps a fraction outside the range', () {
    expect(ItemProgress(fraction: 1.7).fraction, 1.0);
    expect(ItemProgress(fraction: -0.3).fraction, 0.0);
  });

  test('defaults the resume token to none', () {
    expect(ItemProgress(fraction: 0.1).resumeToken, isNull);
  });

  test('two values with the same fraction and token are equal', () {
    final one = ItemProgress(fraction: 0.5, resumeToken: 'lesson:14#q3');
    final other = ItemProgress(fraction: 0.5, resumeToken: 'lesson:14#q3');

    expect(one, other);
    expect(one.hashCode, other.hashCode);
  });

  test('a different token makes a different value', () {
    expect(
      ItemProgress(fraction: 0.5, resumeToken: 'lesson:14#q3'),
      isNot(ItemProgress(fraction: 0.5, resumeToken: 'lesson:15#q1')),
    );
  });

  test('a token that is not valid JSON survives construction', () {
    expect(
      ItemProgress(fraction: 0.5, resumeToken: 'lesson:14#q3').resumeToken,
      'lesson:14#q3',
    );
  });

  test('copyWith replaces the fraction and keeps the token untouched', () {
    final moved = ItemProgress(
      fraction: 0.1,
      resumeToken: 'lesson:14#q3',
    ).copyWith(fraction: 0.2);

    expect(moved.fraction, 0.2);
    expect(moved.resumeToken, 'lesson:14#q3');
  });

  test('copyWith normalises the replacement fraction', () {
    expect(ItemProgress(fraction: 0.1).copyWith(fraction: 9.0).fraction, 1.0);
  });

  test('copyWith replaces the token and keeps the fraction', () {
    final moved = ItemProgress(
      fraction: 0.25,
      resumeToken: 'lesson:6#q1',
    ).copyWith(resumeToken: 'lesson:7#q2');

    expect(moved.fraction, 0.25);
    expect(moved.resumeToken, 'lesson:7#q2');
  });
}
