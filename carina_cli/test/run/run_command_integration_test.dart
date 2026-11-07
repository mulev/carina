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
    // its own and the define is read by a process in a third place.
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
    // Read off the transcript rather than the define: this launch is on a
    // phone, which is told no directory at all (`carina-fqv`), and the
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
}
