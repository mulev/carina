import 'dart:io';

import 'package:carina_cli/src/testing/integration_phases.dart';
import 'package:test/test.dart';

void main() {
  const entrypoint = 'integration_test/all_tests.dart';

  test('phase 1 is one build and one install, reporter pinned', () {
    expect(
      phaseOneArgs(
        entrypoint: entrypoint,
        deviceId: 'AND1',
        flavor: 'fixtures',
      ),
      [
        'test',
        '--no-pub',
        entrypoint,
        '--no-test-assets',
        '--flavor',
        'fixtures',
        '-d',
        'AND1',
        '--reporter',
        'expanded',
      ],
    );
  });

  test('--verbose drops the reporter override and nothing else', () {
    final quiet = phaseOneArgs(
      entrypoint: entrypoint,
      deviceId: 'AND1',
      flavor: 'fixtures',
    );
    final loud = phaseOneArgs(
      entrypoint: entrypoint,
      deviceId: 'AND1',
      flavor: 'fixtures',
      verbose: true,
    );

    expect(loud, quiet.sublist(0, quiet.length - 2));
  });

  test('a flavorless app passes no --flavor and no empty string', () {
    final args = phaseOneArgs(entrypoint: entrypoint, deviceId: 'AND1');

    expect(args, isNot(contains('--flavor')));
    expect(args, isNot(contains('')));
    expect(args, [
      'test',
      '--no-pub',
      entrypoint,
      '--no-test-assets',
      '-d',
      'AND1',
      '--reporter',
      'expanded',
    ]);
  });

  test('phase 2 drives the file with the carina define', () {
    expect(
      phaseTwoArgs(
        target: 'integration_test/gestures_test.dart',
        deviceId: 'IOS1',
        flavor: 'fixtures',
      ),
      [
        'drive',
        '--no-pub',
        '--driver',
        'integration_test_driver.dart',
        '--target',
        'integration_test/gestures_test.dart',
        '--dart-define=CARINA_DEVICE_TESTS=true',
        '--flavor',
        'fixtures',
        '-d',
        'IOS1',
      ],
    );
    expect(integrationDriver, 'integration_test_driver.dart');
  });

  test('a device_only path is passed through unchanged', () {
    // Carina takes paths, not bare filenames: `integration_entrypoint` is
    // already a path, and a second convention beside it would be the only
    // thing to remember.
    expect(
      phaseTwoArgs(
        target: 'integration_test/deep/one_test.dart',
        deviceId: 'X',
      ),
      contains('integration_test/deep/one_test.dart'),
    );
  });

  test('--concurrency=1 is the single-file flag, and phase 1 lacks it', () {
    expect(
      singleFileArgs(
        target: 'integration_test/one_test.dart',
        deviceId: 'AND1',
      ),
      [
        'test',
        '--no-pub',
        'integration_test/one_test.dart',
        '--concurrency=1',
        '--no-test-assets',
        '-d',
        'AND1',
        '--reporter',
        'expanded',
      ],
    );
    expect(
      phaseOneArgs(entrypoint: entrypoint, deviceId: 'AND1'),
      isNot(contains('--concurrency=1')),
    );
  });

  test('nothing under lib/ still names fablum EPIST_DEVICE_TESTS', () {
    final named = [
      for (final entity in Directory('lib').listSync(recursive: true))
        if (entity is File &&
            entity.path.endsWith('.dart') &&
            entity.readAsStringSync().contains('EPIST_DEVICE_TESTS'))
          entity.path,
    ];

    expect(named, isEmpty);
  });
}
