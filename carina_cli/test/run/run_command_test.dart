import 'dart:io';

import 'package:carina_cli/src/carina_command_runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/all_suites_project.dart';
import '../helpers/recording_process_starter.dart';
import '../helpers/run_project.dart';

/// The `--dart-define=<name>=…` argument of [argv], or null when the launch
/// carries none.
String? _define(List<String> argv, String name) {
  for (final argument in argv) {
    if (argument.startsWith('--dart-define=$name=')) {
      return argument.split('=').sublist(2).join('=');
    }
  }
  return null;
}

/// The transcript `script` was told to write — its second argument.
String _transcript(List<String> argv) => argv[1];

void main() {
  test('the command is registered on the carina runner', () {
    expect(CarinaCommandRunner().commands.keys, contains('run'));
  });

  group('device resolution', () {
    test('takes the physical device over the booted simulator', () async {
      final spawn = RecordingSpawn();

      final run = await runCarinaRun(const [], app: appWithRun(), spawn: spawn);

      // The ordering is pickDevice's, not this command's: both devices are
      // attached and the phone wins because it is physical.
      expect(run.code, 0, reason: run.out);
      expect(spawn.argv, containsAllInOrder(['-d', fixturePhone]));
    });

    test('--device wins outright over the ordering', () async {
      final spawn = RecordingSpawn();

      final run = await runCarinaRun(
        ['-d', fixtureSimulator],
        app: appWithRun(),
        spawn: spawn,
      );

      expect(run.code, 0, reason: run.out);
      expect(spawn.argv, containsAllInOrder(['-d', fixtureSimulator]));
    });

    test('no device attached exits 1 and spawns nothing', () async {
      final spawn = RecordingSpawn();

      final run = await runCarinaRun(
        const [],
        app: appWithRun(),
        spawn: spawn,
        starter: runHost(devices: const []),
      );

      expect(run.code, 1);
      expect(spawn.calls, isEmpty);
      expect(run.out, contains('no device'));
    });

    test('a --device nothing matches exits 1, naming the id', () async {
      final spawn = RecordingSpawn();

      final run = await runCarinaRun(
        const ['-d', 'NOPE'],
        app: appWithRun(),
        spawn: spawn,
      );

      expect(run.code, 1);
      expect(spawn.calls, isEmpty);
      expect(run.out, contains('NOPE'));
    });

    test('a scan that failed exits 1 rather than reading as empty', () async {
      final spawn = RecordingSpawn();

      final run = await runCarinaRun(
        const [],
        app: appWithRun(),
        spawn: spawn,
        starter: RecordingProcessStarter(
          (call) => scriptedProcess(stderr: const ['no flutter'], exitCode: 1),
        ),
      );

      expect(run.code, 1);
      expect(spawn.calls, isEmpty);
      expect(run.out, contains('flutter devices'));
    });
  });

  group('the launch', () {
    test('runs flutter under script, with a stamped transcript', () async {
      final spawn = RecordingSpawn();
      final app = appWithRun();

      final run = await runCarinaRun(const [], app: app, spawn: spawn);

      expect(run.code, 0, reason: run.out);
      final launch = spawn.calls.single;
      expect(launch.executable, 'script');
      expect(launch.workingDirectory, app.root);
      expect(launch.arguments.first, '-q');
      final transcript = _transcript(launch.arguments);
      expect(
        p.dirname(transcript),
        p.join(p.absolute(app.root), 'test_logs', 'debug_output'),
      );
      expect(p.basename(transcript), matches(r'^\d{8}_\d{6}\.log$'));
      expect(p.basename(launch.arguments[2]), 'flutter');
      expect(launch.arguments[3], 'run');
    });

    test('prints the device and the transcript it chose', () async {
      final spawn = RecordingSpawn();

      final run = await runCarinaRun(const [], app: appWithRun(), spawn: spawn);

      expect(run.out, contains('Pixel 8'));
      expect(run.out, contains(_transcript(spawn.argv)));
    });
  });

  group('flavor', () {
    test('comes from the run: block', () async {
      final spawn = RecordingSpawn();

      final run = await runCarinaRun(
        const [],
        app: appWithRun(run: 'run:\n  flavor: prod'),
        spawn: spawn,
      );

      expect(run.code, 0, reason: run.out);
      expect(spawn.argv, containsAllInOrder(['--flavor', 'prod']));
    });

    test('--flavor overrides the block', () async {
      final spawn = RecordingSpawn();

      final run = await runCarinaRun(
        const ['--flavor', 'fixtures'],
        app: appWithRun(run: 'run:\n  flavor: prod'),
        spawn: spawn,
      );

      expect(run.code, 0, reason: run.out);
      expect(spawn.argv, containsAllInOrder(['--flavor', 'fixtures']));
      expect(spawn.argv, isNot(contains('prod')));
    });

    test('an app that declares none passes no --flavor at all', () async {
      final spawn = RecordingSpawn();

      await runCarinaRun(const [], app: appWithRun(), spawn: spawn);

      expect(spawn.argv, isNot(contains('--flavor')));
    });
  });

  group('dart-defines', () {
    test('a simulator gets the directory this run created', () async {
      final spawn = RecordingSpawn();
      final app = appWithRun();

      // A simulator is a host process and can write a host path; the phone
      // the default picker takes cannot, which is the case below.
      await runCarinaRun(['-d', fixtureSimulator], app: app, spawn: spawn);

      final logDir = _define(spawn.argv, 'DEBUG_LOG_DIR');
      expect(logDir, p.join(p.absolute(app.root), 'test_logs', 'debug_output'));
      expect(p.isAbsolute(logDir!), isTrue);
      expect(Directory(logDir).existsSync(), isTrue);
      expect(p.dirname(_transcript(spawn.argv)), logDir);
    });

    test('a physical device is told nothing and the session says so', () async {
      final spawn = RecordingSpawn();
      final app = appWithRun();

      final run = await runCarinaRun(const [], app: app, spawn: spawn);

      // Measured on `25028RN03Y`: a phone resolves the host path against its
      // own storage and answers `/Users … Read-only file system`
      // (`carina-fqv`). The transcript is the host's either way.
      expect(_define(spawn.argv, 'DEBUG_LOG_DIR'), isNull);
      expect(run.out, contains('no device-side log mirror'));
      expect(run.out, contains('Pixel 8'));
      expect(
        Directory(p.dirname(_transcript(spawn.argv))).existsSync(),
        isTrue,
      );
    });

    test('threads --dart-define-from-file before the computed ones', () async {
      final spawn = RecordingSpawn();
      final app = appWithRun(run: 'run:\n  dart_define_file: defines.json');
      File(p.join(app.root, 'defines.json')).writeAsStringSync('{}');

      final run = await runCarinaRun(
        ['-d', fixtureSimulator],
        app: app,
        spawn: spawn,
      );

      expect(run.code, 0, reason: run.out);
      final fromFile = spawn.argv.indexOf(
        '--dart-define-from-file=defines.json',
      );
      expect(fromFile, greaterThan(-1));
      expect(
        spawn.argv.indexWhere((a) => a.startsWith('--dart-define=DEBUG_LOG')),
        greaterThan(fromFile),
      );
    });

    test('passes no --dart-define-from-file when none is declared', () async {
      final spawn = RecordingSpawn();

      await runCarinaRun(const [], app: appWithRun(), spawn: spawn);

      expect(
        spawn.argv.any((a) => a.startsWith('--dart-define-from-file')),
        isFalse,
      );
    });

    test(
      'a declared file that is missing exits 2 and spawns nothing',
      () async {
        final spawn = RecordingSpawn();

        final run = await runCarinaRun(
          const [],
          app: appWithRun(run: 'run:\n  dart_define_file: absent.json'),
          spawn: spawn,
        );

        expect(run.code, 2);
        expect(spawn.calls, isEmpty);
        expect(run.out, contains('absent.json'));
      },
    );

    test('--dart-define repeats, in order, after DEBUG_LOG_DIR', () async {
      final spawn = RecordingSpawn();

      await runCarinaRun(
        const [
          '-d',
          fixtureSimulator,
          '--dart-define',
          'A=1',
          '--dart-define',
          'B=2',
        ],
        app: appWithRun(),
        spawn: spawn,
      );

      final defines = [
        for (final argument in spawn.argv)
          if (argument.startsWith('--dart-define=')) argument.split('=')[1],
      ];
      expect(defines, ['DEBUG_LOG_DIR', 'A', 'B']);
      expect(_define(spawn.argv, 'A'), '1');
      expect(_define(spawn.argv, 'B'), '2');
    });

    test('on a phone the repeated defines are the only ones', () async {
      final spawn = RecordingSpawn();

      await runCarinaRun(
        const ['--dart-define', 'A=1', '--dart-define', 'B=2'],
        app: appWithRun(),
        spawn: spawn,
      );

      expect(
        [
          for (final argument in spawn.argv)
            if (argument.startsWith('--dart-define=')) argument.split('=')[1],
        ],
        ['A', 'B'],
      );
    });
  });

  group('refusals', () {
    test('a non-Darwin host exits 1, naming script and macOS', () async {
      final spawn = RecordingSpawn();

      final run = await runCarinaRun(
        const [],
        app: appWithRun(),
        spawn: spawn,
        darwin: false,
      );

      expect(run.code, 1);
      expect(spawn.calls, isEmpty);
      expect(run.out, contains('script'));
      expect(run.out, contains('macOS'));
    });

    test('a run: block with a third key exits 2 and spawns nothing', () async {
      // The regression that keeps the computed DEBUG_LOG_DIR out of config.
      final spawn = RecordingSpawn();

      final run = await runCarinaRun(
        const [],
        app: appWithRun(run: 'run:\n  debug_log_dir: somewhere'),
        spawn: spawn,
      );

      expect(run.code, 2);
      expect(spawn.calls, isEmpty);
      expect(run.out, contains('debug_log_dir'));
    });

    test('no carina.yaml exits 2', () async {
      final app = appWithRun();
      File(app.carinaYaml).deleteSync();

      final run = await runCarinaRun(
        const [],
        app: app,
        spawn: RecordingSpawn(),
      );

      expect(run.code, 2);
      expect(run.out, contains('carina.yaml'));
    });
  });

  group('exit code', () {
    test('passes a clean finish through', () async {
      final run = await runCarinaRun(
        const [],
        app: appWithRun(),
        spawn: RecordingSpawn(),
      );

      expect(run.code, 0, reason: run.out);
    });

    test('passes a failure through', () async {
      final run = await runCarinaRun(
        const [],
        app: appWithRun(),
        spawn: RecordingSpawn(code: 3),
      );

      expect(run.code, 3);
    });

    test('maps a child killed by SIGINT to 130', () async {
      final run = await runCarinaRun(
        const [],
        app: appWithRun(),
        spawn: RecordingSpawn(code: -2),
      );

      expect(run.code, 130);
    });
  });
}
