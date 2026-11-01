import 'package:carina/debug.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<int> countEvents(
    List<CarinaAcceleration> readings, {
    double threshold = kCarinaShakeThreshold,
  }) async {
    final events = await carinaShakeTrigger(
      Stream.fromIterable(readings),
      threshold: threshold,
    ).toList();
    return events.length;
  }

  test('a reading at the threshold emits one event', () async {
    expect(
      await countEvents([
        const CarinaAcceleration(x: kCarinaShakeThreshold, y: 0, z: 0),
      ]),
      1,
    );
  });

  test('a reading below the threshold emits nothing', () async {
    expect(await countEvents([const CarinaAcceleration(x: 5, y: -5, z: 5)]), 0);
  });

  test('magnitude is the largest absolute axis, not the vector sum', () async {
    // |(9, 9, 9)| is 15.6 as a vector sum but 9 as a peak axis.
    expect(await countEvents([const CarinaAcceleration(x: 9, y: 9, z: 9)]), 0);
    expect(
      await countEvents([const CarinaAcceleration(x: 0, y: -16, z: 0)]),
      1,
    );
  });

  test('a caller-supplied threshold replaces the default', () async {
    final readings = [const CarinaAcceleration(x: 8, y: 0, z: 0)];
    expect(await countEvents(readings), 0);
    expect(await countEvents(readings, threshold: 5), 1);
  });

  test('a const reading built by name trips the threshold', () async {
    expect(
      await countEvents(const [CarinaAcceleration(x: 0, y: -16, z: 0)]),
      1,
    );
  });
}
