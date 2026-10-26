import 'dart:io';

import 'package:carina_cli/src/shots/shot_delivery.dart';
import 'package:test/test.dart';

const _contract = '''
{"profiles": {"iphone": {"platform": "ios", "match": "iPhone"},
              "ipad":   {"platform": "ios", "match": "iPad"}},
 "shots": {"S01": {"slug": "a", "state": "b", "devices": ["iphone", "ipad"],
                   "theme": "light"},
           "S02": {"slug": "c", "state": "d", "devices": ["iphone"],
                   "theme": "light"},
           "S03": {"slug": "e", "state": "f", "devices": ["ipad"],
                   "theme": "light", "optional": true}}}
''';

void main() {
  late Directory workspace;
  late String buildRoot;
  late String outRoot;

  setUp(() {
    workspace = Directory.systemTemp.createTempSync('carina_shots_deliver_');
    buildRoot = '${workspace.path}/build';
    outRoot = '${workspace.path}/out';
  });

  tearDown(() {
    if (workspace.existsSync()) workspace.deleteSync(recursive: true);
  });

  void capture(
    String locale,
    String profile,
    String shot, {
    List<int> bytes = const [137, 80, 78, 71],
  }) => File('$buildRoot/$locale/$profile/$shot.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes);

  ShotDeliveryResult deliver({
    List<String> locales = const ['en'],
    List<String> expected = const ['S01', 'S02'],
  }) => deliverShots(
    buildRoot: buildRoot,
    profile: 'iphone',
    outRoot: outRoot,
    version: '1.2.0',
    locales: locales,
    expected: expected,
  );

  group('expectedShots', () {
    test('is the profile shots the gate covers, in contract order', () {
      expect(expectedShots(_contract, profile: 'iphone'), ['S01', 'S02']);
    });

    test('leaves an optional shot out of the gate', () {
      expect(expectedShots(_contract, profile: 'ipad'), ['S01']);
    });

    test('an explicit id puts an optional shot back under the gate', () {
      expect(expectedShots(_contract, profile: 'ipad', only: ['S03']), ['S03']);
    });

    test('an id the contract does not know fails before any device', () {
      expect(
        () => expectedShots(_contract, profile: 'ipad', only: ['S99']),
        throwsArgumentError,
      );
    });
  });

  group('deliverShots', () {
    test('a complete run copies every PNG under version and locale', () {
      capture('en', 'iphone', 'S01');
      capture('en', 'iphone', 'S02');

      final result = deliver();

      expect(result.missing, isEmpty);
      expect(result.copied, 2);
      expect(File('$outRoot/1.2.0/en/iphone/S01.png').readAsBytesSync(), [
        137,
        80,
        78,
        71,
      ]);
    });

    test('another profile in the same build root is left alone', () {
      capture('en', 'iphone', 'S01');
      capture('en', 'iphone', 'S02');
      capture('en', 'ipad', 'S01');

      deliver();

      expect(Directory('$outRoot/1.2.0/en/ipad').existsSync(), isFalse);
    });

    test('a missing shot is reported per locale and fails the run', () {
      capture('en', 'iphone', 'S01');
      capture('de', 'iphone', 'S01');
      capture('de', 'iphone', 'S02');

      final result = deliver(locales: ['en', 'de']);

      expect(result.missing, ['en iphone S02']);
    });

    test('a zero-byte PNG is treated as missing, not delivered', () {
      capture('en', 'iphone', 'S01');
      capture('en', 'iphone', 'S02', bytes: const []);

      final result = deliver();

      expect(result.missing, ['en iphone S02']);
      expect(File('$outRoot/1.2.0/en/iphone/S02.png').existsSync(), isFalse);
    });

    test('an unwritable output root fails rather than reporting success', () {
      capture('en', 'iphone', 'S01');
      File(outRoot).writeAsStringSync('not a directory');

      expect(deliver, throwsA(isA<FileSystemException>()));
    });
  });
}
