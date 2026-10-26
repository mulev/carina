import 'dart:io';

import 'package:carina_shots/carina_shots.dart';
import 'package:flutter_test/flutter_test.dart';

final ShotCatalog _catalog = ShotCatalog.parse(
  File('test/fixtures/shots.json').readAsStringSync(),
);

ShotScene<String> _scene(String id) => ShotScene<String>(
  id: id,
  arrange: (tester, fixture) async {},
  restore: (tester) async {},
);

List<String> _ids(List<ShotScene<String>> scenes) =>
    scenes.map((scene) => scene.id).toList();

void main() {
  test('keeps only the scenes the contract puts on the device', () {
    final selected = scenesForDevice(
      [_scene('S01'), _scene('S02'), _scene('S03')],
      _catalog,
      'ipad',
    );

    expect(_ids(selected), ['S01', 'S03']);
  });

  test('returns them in contract order whatever order they arrive in', () {
    final selected = scenesForDevice(
      [_scene('S03'), _scene('S01'), _scene('S02')],
      _catalog,
      'iphone',
    );

    expect(_ids(selected), ['S01', 'S02']);
  });

  test('throws on a scene id the contract does not know', () {
    expect(
      () => scenesForDevice([_scene('S99')], _catalog, 'iphone'),
      throwsStateError,
    );
  });

  test('throws when two scenes claim one shot', () {
    expect(
      () => scenesForDevice([_scene('S01'), _scene('S01')], _catalog, 'iphone'),
      throwsArgumentError,
    );
  });

  test('throws on a duplicate even when the device filter drops it', () {
    expect(
      () => scenesForDevice([_scene('S03'), _scene('S03')], _catalog, 'iphone'),
      throwsArgumentError,
    );
  });

  test('a contract shot with no scene is simply absent', () {
    final selected = scenesForDevice([_scene('S01')], _catalog, 'android');

    expect(_ids(selected), ['S01']);
  });

  test('an empty only means every scene the device is entitled to', () {
    final selected = scenesForDevice(
      [_scene('S01'), _scene('S02')],
      _catalog,
      'android',
    );

    expect(_ids(selected), ['S01', 'S02']);
  });

  test('a single id narrows the batch', () {
    final selected = scenesForDevice(
      [_scene('S01'), _scene('S02')],
      _catalog,
      'iphone',
      only: 'S02',
    );

    expect(_ids(selected), ['S02']);
  });

  test('a list is trimmed and comes back in contract order', () {
    final selected = scenesForDevice(
      [_scene('S02'), _scene('S01')],
      _catalog,
      'iphone',
      only: ' S02 , S01 ',
    );

    expect(_ids(selected), ['S01', 'S02']);
  });

  test('an id outside the contract fails at once', () {
    expect(
      () => scenesForDevice([_scene('S01')], _catalog, 'iphone', only: 'S99'),
      throwsStateError,
    );
  });

  test('only never overrides the device', () {
    final selected = scenesForDevice(
      [_scene('S03')],
      _catalog,
      'iphone',
      only: 'S03',
    );

    expect(selected, isEmpty);
  });
}
