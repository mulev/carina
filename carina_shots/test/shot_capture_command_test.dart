import 'package:carina_shots/carina_shots.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('shotOutputPath', () {
    test('composes buildRoot/locale/device/shot.png', () {
      expect(
        shotOutputPath(
          buildRoot: 'build/carina_shots',
          locale: 'pt-br',
          device: 'ipad',
          shot: 'S03',
        ),
        'build/carina_shots/pt-br/ipad/S03.png',
      );
    });

    test('rejects an empty, nested or climbing segment', () {
      for (final bad in ['', 'a/b', '..']) {
        expect(
          () => shotOutputPath(
            buildRoot: 'build',
            locale: bad,
            device: 'ipad',
            shot: 'S01',
          ),
          throwsArgumentError,
          reason: '"$bad" is not a single path segment',
        );
      }
    });
  });

  group('captureCommand', () {
    test('photographs iOS with simctl, which writes the file itself', () {
      final command = captureCommand(
        platform: 'ios',
        udid: 'UDID-1',
        outputPath: '/tmp/S01.png',
      );

      expect(command.executable, 'xcrun');
      expect(command.arguments, [
        'simctl',
        'io',
        'UDID-1',
        'screenshot',
        '--type=png',
        '--mask=ignored',
        '/tmp/S01.png',
      ]);
      expect(command.stdoutIsImage, isFalse);
    });

    test('photographs Android with adb exec-out, which streams the PNG', () {
      final command = captureCommand(
        platform: 'android',
        udid: 'emulator-5554',
        outputPath: '/tmp/S01.png',
      );

      expect(command.executable, 'adb');
      expect(command.arguments, [
        '-s',
        'emulator-5554',
        'exec-out',
        'screencap',
        '-p',
      ]);
      expect(command.stdoutIsImage, isTrue);
    });

    test('rejects a platform it has no tool for', () {
      expect(
        () => captureCommand(
          platform: 'windows',
          udid: 'x',
          outputPath: '/tmp/S01.png',
        ),
        throwsArgumentError,
      );
    });
  });
}
