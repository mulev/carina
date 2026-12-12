import 'package:carina/observability.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late NoOpRemoteConfigService remoteConfig;

  setUp(() {
    remoteConfig = NoOpRemoteConfigService();
  });

  group('NoOpRemoteConfigService', () {
    test('initialize does nothing and does not throw', () async {
      await expectLater(remoteConfig.initialize(), completes);
    });

    test('getString returns empty string', () {
      expect(remoteConfig.getString('any_key'), equals(''));
    });

    test('getBool returns false', () {
      expect(remoteConfig.getBool('any_key'), isFalse);
    });

    test('getInt returns 0', () {
      expect(remoteConfig.getInt('any_key'), equals(0));
    });

    test('getDouble returns 0.0', () {
      expect(remoteConfig.getDouble('any_key'), equals(0.0));
    });

    test('fetchAndActivate returns false', () async {
      expect(await remoteConfig.fetchAndActivate(), isFalse);
    });

    test('setDefaults does nothing and does not throw', () async {
      await expectLater(remoteConfig.setDefaults({'enabled': true}), completes);
    });

    test('isEnabled returns false', () {
      expect(remoteConfig.isEnabled, isFalse);
    });
  });
}
