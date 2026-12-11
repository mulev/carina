import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:test/test.dart';

import '../helpers/all_suites_project.dart';
import '../helpers/testing_project.dart';

void main() {
  test('carina test all lists every flag it accepts', () async {
    final run = await runCarinaTest(['test', 'all', '--help'], fullHost().call);

    for (final flag in const [
      '--skip-unit',
      '--skip-native',
      '--skip-integration',
      '--unit-only',
      '--native-only',
      '--integration-only',
      '--skip-android',
      '--skip-ios',
      '--android-device',
      '--ios-device',
      '--ios-class',
      '--fail-fast',
      '--no-rerun',
      '--clean',
      '--verbose',
      '--parallel',
    ]) {
      expect(run.out, contains(flag));
    }
  });

  group('an invocation that checks nothing is a usage error', () {
    for (final flags in const [
      ['--skip-unit', '--skip-native', '--skip-integration'],
      ['--unit-only', '--skip-unit'],
    ]) {
      test(flags.join(' '), () async {
        final app = allSuitesApp();
        final host = fullHost();

        final run = await runAll(flags, host, app);

        expect(run.code, 2, reason: run.out);
        expect(run.out, contains('--skip'));
        expect(host.calls, isEmpty);
      });
    }
  });

  test(
    'an unknown flag raises the UsageException bin/carina.dart maps to 64',
    () async {
      final app = allSuitesApp();

      await expectLater(
        runAll(['--nope'], fullHost(), app),
        throwsA(isA<UsageException>()),
      );
    },
  );

  test('a carina.yaml carina cannot read exits 2 and spawns nothing', () async {
    final app = appWithTests(tests: 'tests:\n  exclude_tag: [capture]');
    final host = fullHost();

    final run = await runAll(const [], host, app);

    expect(run.code, 2);
    expect(run.out, contains('exclude_tag'));
    expect(host.calls, isEmpty);
  });

  test('a root with no carina.yaml exits 2 and spawns nothing', () async {
    final root = Directory.systemTemp.createTempSync('carina_all_no_yaml_');
    addTearDown(() => root.deleteSync(recursive: true));
    final host = fullHost();

    final run = await runCarinaTest([
      'test',
      'all',
      '--root',
      root.path,
    ], host.call);

    expect(run.code, 2);
    expect(host.calls, isEmpty);
  });

  test('dependencies resolve exactly once for the whole run', () async {
    final app = allSuitesApp();
    final host = fullHost();

    final run = await runAll(const [], host, app);

    expect(run.code, 0, reason: run.out);
    expect(
      callsTo(host, 'flutter').where((call) => call.arguments.first == 'pub'),
      hasLength(1),
    );
    expect(callsTo(host, 'git'), hasLength(1));
  });

  test('a refused resolution aborts before any suite spawns', () async {
    final app = allSuitesApp();
    final host = fullHost(enforced: 1);

    final run = await runAll(const [], host, app);

    expect(run.code, 1);
    expect(run.out, contains('Dependencies'));
    expect(callsTo(host, 'gradlew'), isEmpty);
    expect(callsTo(host, 'xcodebuild'), isEmpty);
    expect(
      callsTo(host, 'flutter').where((call) => call.arguments.first == 'test'),
      isEmpty,
    );
  });

  group('the verdict', () {
    test('a green run exits 0 and names every suite that ran', () async {
      final app = allSuitesApp();

      final run = await runAll(const [], fullHost(), app);

      expect(run.code, 0, reason: run.out);
      expect(
        run.out,
        contains(
          'ALL RUN SUITES PASSED: Unit / widget tests, Native unit tests, '
          'Integration tests',
        ),
      );
    });

    test('--fail-fast stops after the first failing suite', () async {
      final app = allSuitesApp();
      final host = fullHost(unit: 1);

      final run = await runAll(const ['--fail-fast'], host, app);

      expect(run.code, 1);
      expect(run.out, contains('fail-fast'));
      expect(callsTo(host, 'gradlew'), isEmpty);
      expect(callsTo(host, 'xcodebuild'), isEmpty);
    });

    test('an excluded suite is a skip row and keeps the run green', () async {
      final app = allSuitesApp();

      final run = await runAll(const ['--skip-integration'], fullHost(), app);

      expect(run.code, 0, reason: run.out);
      expect(run.out, contains('SKIP'));
      expect(
        run.out,
        contains(
          'ALL RUN SUITES PASSED: Unit / widget tests, '
          'Native unit tests\n',
        ),
      );
    });
  });
}
