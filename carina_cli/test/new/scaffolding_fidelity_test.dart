import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/render_brick.dart';

/// The repo's own runner, which the brick ships byte for byte.
final File _repoValidate = File(
  p.join(Directory.current.parent.path, 'validate'),
);

void main() {
  test('the brick ships the repo runner byte for byte', () {
    final template = File(p.join(brickDirectory.path, '__brick__', 'validate'));

    expect(
      template.readAsBytesSync(),
      _repoValidate.readAsBytesSync(),
      reason: 'the runner is placed, never edited — copy it again',
    );
  });

  test('the generated validators.conf defines the three rows', () async {
    final app = await renderBrick(['demo_app']);
    final rows = File('${app.path}/validators.conf')
        .readAsLinesSync()
        .where((line) => line.contains('|') && !line.startsWith('#'))
        .map((line) => line.split('|').map((f) => f.trim()).toList())
        .toList();

    expect(rows.map((row) => '${row[0]}/${row[1]}'), [
      'phase-exit/static',
      'phase-exit/suites',
      'finalize/all',
    ]);
    for (final row in rows) {
      expect(row[2], isNotEmpty, reason: '${row[1]} has no command');
    }
  });

  test(
    'the generated validators.conf passes the flags the runner needs',
    () async {
      final app = await renderBrick(['demo_app']);
      final commands = {
        for (final line in File(
          '${app.path}/validators.conf',
        ).readAsLinesSync())
          if (line.contains('|') && !line.startsWith('#'))
            line.split('|')[1].trim(): line.split('|')[2].trim(),
      };

      expect(commands['suites'], contains('--no-rerun'));
      expect(commands['all'], contains('--parallel'));
    },
  );

  test('the generated orchestrator passes its own selftest', () async {
    final app = await renderBrick(['demo_app', '--integration-tests']);

    final result = Process.runSync('bash', [
      p.join(app.path, 'scripts', 'selftest_all_tests_runner.sh'),
    ]);

    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
  });

  test('the orchestrator selftest fails when it checked no row', () async {
    final app = await renderBrick(['demo_app']);
    final conf = File('${app.path}/validators.conf');
    conf.writeAsStringSync(
      conf
          .readAsLinesSync()
          .where((line) => !line.contains('./scripts/run_all_tests.sh'))
          .join('\n'),
    );

    final result = Process.runSync('bash', [
      p.join(app.path, 'scripts', 'selftest_all_tests_runner.sh'),
    ]);

    expect(
      result.exitCode,
      isNot(0),
      reason: 'zero rows checked is a failed check, not a pass',
    );
  });

  test(
    'the generated .gitignore keeps the ledger and drops the noise',
    () async {
      final ignored = File(
        '${(await renderBrick(['demo_app'])).path}/.gitignore',
      ).readAsLinesSync().map((line) => line.trim()).toList();

      expect(
        ignored,
        containsAll(['test_logs/', 'builds/', '.dart_tool/', '.fvm/']),
      );
      expect(ignored, isNot(contains('ledger')));
    },
  );

  test('the generated Makefile drives the build-number script', () async {
    final app = await renderBrick(['demo_app']);
    final makefile = File('${app.path}/Makefile').readAsStringSync();

    expect(makefile, contains('scripts/build_number.sh'));
    expect(makefile, contains('demo_app-'));
  });

  test('every shipped shell script passes a syntax check', () async {
    final app = await renderBrick([
      'demo_app',
      '--store',
      '--integration-tests',
    ]);
    final scripts = filesIn(app).where((f) => f.endsWith('.sh')).toList();

    expect(scripts, isNotEmpty);
    for (final script in scripts) {
      final result = Process.runSync('bash', ['-n', p.join(app.path, script)]);
      expect(result.exitCode, 0, reason: '$script: ${result.stderr}');
    }
    final runner = Process.runSync('sh', ['-n', p.join(app.path, 'validate')]);
    expect(runner.exitCode, 0, reason: 'validate: ${runner.stderr}');
  });
}
