import 'dart:io';

import 'package:carina_cli/src/shots/shot_device_scan.dart';
import 'package:test/test.dart';

final String _devices = File(
  'test/shots/fixtures/devices.json',
).readAsStringSync();

const _contract = '''
{"profiles": {"iphone":  {"platform": "ios",     "match": "iPhone"},
              "ipad":    {"platform": "ios",     "match": "iPad"},
              "android": {"platform": "android", "match": "android"}},
 "shots": {"S01": {"slug": "a", "state": "b",
                   "devices": ["iphone", "ipad", "android"],
                   "theme": "light"}}}
''';

Map<String, ShotProfile> get _profiles => parseProfiles(_contract);

void main() {
  group('parseProfiles', () {
    test('reads the profiles block in declaration order', () {
      expect(_profiles.keys, ['iphone', 'ipad', 'android']);
      expect(_profiles['android'], (platform: 'android', match: 'android'));
    });

    test('rejects a contract with no profiles block', () {
      expect(
        () => parseProfiles('{"shots": {}}'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('resolveProfiles', () {
    test('resolves each profile to a distinct device', () {
      final scan = resolveProfiles(_profiles, _devices);

      expect(scan.unresolved, isEmpty);
      expect(scan.resolved.map((profile) => profile.key), [
        'iphone',
        'ipad',
        'android',
      ]);
      expect(
        scan.resolved.map((profile) => profile.deviceId).toSet(),
        hasLength(3),
      );
      expect(
        scan.resolved.firstWhere((p) => p.key == 'android').platform,
        'android',
      );
    });

    test('an explicit device wins over the scan', () {
      final scan = resolveProfiles(
        _profiles,
        _devices,
        explicit: {'ipad': 'MY-OWN-IPAD'},
      );

      expect(
        scan.resolved.firstWhere((p) => p.key == 'ipad').deviceId,
        'MY-OWN-IPAD',
      );
    });

    test('a profile with no match is reported, not thrown', () {
      final scan = resolveProfiles({
        'tv': (platform: 'tvos', match: 'Apple TV'),
      }, _devices);

      expect(scan.resolved, isEmpty);
      expect(scan.unresolved['tv'], contains('no device'));
    });

    test('two matches for one profile are reported, not guessed', () {
      final scan = resolveProfiles({
        'ios': (platform: 'ios', match: 'i'),
      }, _devices);

      expect(scan.resolved, isEmpty);
      expect(scan.unresolved['ios'], contains('2 devices'));
    });

    test('a physical iOS device is refused, its status bar is not ours', () {
      const attached = '''
[{"name": "Mike's iPhone", "id": "00008110-001", "isSupported": true,
  "targetPlatform": "ios", "emulator": false, "sdk": "iOS 18.2"}]
''';

      final scan = resolveProfiles({
        'iphone': (platform: 'ios', match: 'iPhone'),
      }, attached);

      expect(scan.resolved, isEmpty);
      expect(scan.unresolved['iphone'], contains('status bar'));
    });

    test('an explicit device needs no scan at all', () {
      final scan = resolveProfiles(
        {'iphone': (platform: 'ios', match: 'iPhone')},
        '[]',
        explicit: {'iphone': 'UDID-1'},
      );

      expect(scan.resolved.single.deviceId, 'UDID-1');
    });
  });
}
