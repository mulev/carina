import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/all_suites_project.dart';
import '../helpers/run_project.dart';

void main() {
  test('a sibling checkout is launched from its own root', () async {
    // The tree is not the current directory and `--root` names it the way a
    // developer would: relatively. Everything the launch carries has to be
    // absolute anyway, because the child runs with a working directory of
    // its own.
    final spawn = RecordingSpawn();
    final app = appWithRun(run: 'run:\n  flavor: prod');
    final relative = p.relative(app.root, from: Directory.current.path);
    expect(p.isAbsolute(relative), isFalse);

    final run = await runCarinaRun(
      const [],
      app: app,
      spawn: spawn,
      root: relative,
    );

    expect(run.code, 0, reason: run.out);
    // Read off the transcript: no device is told a log directory, and the
    // transcript is the one path the relative root has to resolve.
    final logDir = p.dirname(spawn.argv[1]);
    // Absolute, and never textually normalized: collapsing the `..` segments
    // a relative root produces would resolve them past the symlinks on the
    // way, the hazard `proc/tool_paths.dart` already documents.
    expect(p.isAbsolute(logDir), isTrue);
    expect(Directory(logDir).existsSync(), isTrue);
    expect(
      Directory(logDir).resolveSymbolicLinksSync(),
      Directory(
        p.join(app.root, 'test_logs', 'debug_output'),
      ).resolveSymbolicLinksSync(),
    );
    expect(p.isAbsolute(spawn.argv[1]), isTrue);
    expect(spawn.argv, containsAllInOrder(['-d', fixturePhone]));
  });

  test('tests: and run: live in one document without interfering', () async {
    final spawn = RecordingSpawn();
    final app = appWithRun(
      run:
          'tests:\n'
          '  flavor: fixtures\n'
          '  exclude_tags: [capture]\n'
          'run:\n'
          '  flavor: prod\n',
    );

    final run = await runCarinaRun(const [], app: app, spawn: spawn);

    expect(run.code, 0, reason: run.out);
    final config = CarinaYaml.parse(
      File(app.carinaYaml).readAsStringSync(),
      path: app.carinaYaml,
    );
    expect(config.tests.flavor, 'fixtures');
    expect(config.tests.excludeTags, ['capture']);
    expect(config.run.flavor, 'prod');
    // The launch takes the run: block's flavor, never the test rig's.
    expect(spawn.argv, containsAllInOrder(['--flavor', 'prod']));
    expect(spawn.argv, isNot(contains('fixtures')));
  });

  test('a session launched from a relative root leaves one plain-text '
      'transcript', () async {
    // An iOS build as flutter_tools writes it into the pty: a spinner that a
    // colored warning replaces via `\r ESC[K`, the elapsed time written over
    // the margin, the app's own prints with emoji.
    const raw =
        'Launching lib/main.dart on iPhone 16 in debug mode...\r\n'
        'Running Xcode build...    ⡠\b⠤\b⠔\r\x1B[K'
        '\x1B[1mSwift Package Manager\x1B[22m: '
        '\x1B[36mpermission_handler_apple\x1B[39m\r\n'
        'Xcode build done.    ⠒\b⠊\b \b\b\b\b 12,3s\r\n'
        'Syncing files to device iPhone 16...    ⡠\r\x1B[K'
        'flutter: [carina] debug log: /tmp/x.log\r\n'
        'flutter: 🐛 boot → ready\r\n';
    final spawn = RecordingSpawn(writes: utf8.encode(raw));
    final app = appWithRun();
    final relative = p.relative(app.root, from: Directory.current.path);

    final run = await runCarinaRun(
      const [],
      app: app,
      spawn: spawn,
      root: relative,
    );

    expect(run.code, 0, reason: run.out);
    final logDir = Directory(p.dirname(spawn.argv[1]));
    final files = logDir.listSync();
    expect(files, hasLength(1));
    final transcript = File(files.single.path);
    final text = transcript.readAsStringSync();
    expect(text, isNot(contains('\x1B')));
    expect(text, isNot(contains('\b')));
    expect(transcript.readAsLinesSync(), [
      'Launching lib/main.dart on iPhone 16 in debug mode...',
      'Swift Package Manager: permission_handler_apple',
      'Xcode build done.  12,3s',
      'flutter: [carina] debug log: /tmp/x.log',
      'flutter: 🐛 boot → ready',
    ]);
  });

  test('every device kind gets the same single transcript', () async {
    // One log per session wherever the app runs: the simulator, a host
    // process that could write a host path, is told no more than the
    // phone, which cannot.
    for (final args in [
      ['-d', fixtureSimulator],
      <String>[], // the picker's default: the physical phone
    ]) {
      final app = appWithRun();
      final spawn = RecordingSpawn(writes: utf8.encode('flutter: booted\r\n'));

      final run = await runCarinaRun(args, app: app, spawn: spawn);

      expect(run.code, 0, reason: run.out);
      expect(
        spawn.argv.where((a) => a.startsWith('--dart-define')),
        isEmpty,
        reason: '$args',
      );
      final logs = Directory(
        p.join(app.root, 'test_logs', 'debug_output'),
      ).listSync();
      expect(logs, hasLength(1), reason: '$args');
      expect(p.basename(logs.single.path), p.basename(spawn.argv[1]));
      expect(File(logs.single.path).readAsStringSync(), 'flutter: booted\n');
    }
  });
}
