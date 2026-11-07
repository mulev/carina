import 'dart:io';

import 'package:carina_cli/src/devices/device.dart';
import 'package:carina_cli/src/shots/shot_device_scan.dart';
import 'package:test/test.dart';

final List<Device> _devices = parseMachineDevices(
  File('test/shots/fixtures/devices.json').readAsStringSync(),
);

const _contract = '''
{"profiles": {"iphone":  {"platform": "ios",     "match": "iPhone"},
              "ipad":    {"platform": "ios",     "match": "iPad"},
              "android": {"platform": "android", "match": "android"}},
 "shots": {"S01": {"slug": "a", "state": "b",
                   "devices": ["iphone", "ipad", "android"],
                   "theme": "light"}}}
''';

Map<String, ShotProfile> get _profiles => parseProfiles(_contract);

Device _device(
  String id, {
  required String platform,
  String? name,
  bool virtual = true,
}) => Device(
  id: id,
  name: name ?? id,
  targetPlatform: platform,
  isVirtual: virtual,
  isRunning: true,
);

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

    test('the scan is the mobile device list, nothing else', () {
      expect(
        _devices.map((device) => device.id),
        isNot(anyElement(anyOf('macos', 'chrome'))),
        reason: 'a desktop row is never a capture subject',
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

    test('two matches with no one to ask are reported, not guessed', () {
      final scan = resolveProfiles({
        'ios': (platform: 'ios', match: 'i'),
      }, _devices);

      expect(scan.resolved, isEmpty);
      expect(
        scan.unresolved['ios'],
        allOf(contains('2 devices'), contains('--device ios=')),
      );
    });

    test('two matches are resolved by the chooser when there is one', () {
      final asked = <String, List<String>>{};

      final scan = resolveProfiles(
        {'ios': (platform: 'ios', match: 'i')},
        _devices,
        choose: (profile, matches) {
          asked[profile] = [for (final device in matches) device.id];
          return matches.last;
        },
      );

      expect(asked.keys, ['ios']);
      expect(asked['ios'], hasLength(2));
      expect(scan.unresolved, isEmpty);
      expect(scan.resolved.single.deviceId, asked['ios']!.last);
    });

    test('a physical iOS device is refused, its status bar is not ours', () {
      final scan = resolveProfiles(
        {'iphone': (platform: 'ios', match: 'iPhone')},
        [
          _device(
            '00008110-001',
            platform: 'ios',
            name: "Mike's iPhone",
            virtual: false,
          ),
        ],
      );

      expect(scan.resolved, isEmpty);
      expect(scan.unresolved['iphone'], contains('status bar'));
    });

    test('the refusal outranks the chooser', () {
      final physical = _device(
        '00008110-001',
        platform: 'ios',
        name: "Mike's iPhone",
        virtual: false,
      );

      final scan = resolveProfiles(
        {'iphone': (platform: 'ios', match: 'iPhone')},
        [physical, _device('UDID-1', platform: 'ios', name: 'iPhone 16 Pro')],
        choose: (profile, matches) => physical,
      );

      expect(scan.resolved, isEmpty);
      expect(scan.unresolved['iphone'], contains('status bar'));
    });

    test('an explicit device needs no scan at all', () {
      final scan = resolveProfiles(
        {'iphone': (platform: 'ios', match: 'iPhone')},
        const [],
        explicit: {'iphone': 'UDID-1'},
      );

      expect(scan.resolved.single.deviceId, 'UDID-1');
    });
  });
}
