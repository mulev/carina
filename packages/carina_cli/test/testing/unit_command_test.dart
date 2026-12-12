import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';
import '../helpers/testing_project.dart';

/// The `tests:` block the cases run against.
const _testsBlock = '''
tests:
  exclude_tags: [capture]
  noise: "^🐛"''';

void main() {
  test('a root with no carina.yaml is a usage error', () async {
    final root = Directory.systemTemp.createTempSync('carina_no_yaml_');
    addTearDown(() => root.deleteSync(recursive: true));
    final host = testHost();

    final run = await runCarinaTest([
      'test',
      'unit',
      '--root',
      root.path,
    ], host.call);

    expect(run.code, 2);
    expect(run.out, contains(root.path));
    expect(host.calls, isEmpty);
  });

  test('a carina.yaml carina cannot read is a usage error', () async {
    final app = appWithTests(tests: 'tests:\n  exclude_tag: [capture]');

    final run = await runCarinaTest([
      'test',
      'unit',
      '--root',
      app.root,
    ], testHost().call);

    expect(run.code, 2);
    expect(run.out, contains('exclude_tag'));
  });

  test('a green suite exits 0', () async {
    final app = appWithTests(tests: _testsBlock);

    final run = await runCarinaTest([
      'test',
      'unit',
      '--root',
      app.root,
    ], testHost().call);

    expect(run.code, 0, reason: run.out);
  });

  test('a failing suite exits 1', () async {
    final app = appWithTests(tests: _testsBlock);

    final run = await runCarinaTest([
      'test',
      'unit',
      '--root',
      app.root,
    ], testHost(testExit: 1).call);

    expect(run.code, 1);
  });

  test('a refused resolution exits 1 and names the app', () async {
    final app = appWithTests(tests: _testsBlock, resolved: false);

    final run = await runCarinaTest([
      'test',
      'unit',
      '--root',
      app.root,
    ], testHost(tracked: 1).call);

    expect(run.code, 1);
    expect(run.out, contains(app.root));
  });

  test('--verbose reaches the suite', () async {
    final app = appWithTests(tests: _testsBlock);
    final filtered = testHost(prints: const ['🐛 debug line']);
    final verbose = testHost(prints: const ['🐛 debug line']);

    final quiet = await runCarinaTest([
      'test',
      'unit',
      '--root',
      app.root,
    ], filtered.call);
    final loud = await runCarinaTest([
      'test',
      'unit',
      '--verbose',
      '--root',
      app.root,
    ], verbose.call);

    expect(quiet.out, isNot(contains('🐛 debug line')));
    expect(loud.out, contains('🐛 debug line'));
  });

  test('--coverage reaches the suite', () async {
    final app = appWithTests(tests: _testsBlock);
    final host = testHost();

    await runCarinaTest([
      'test',
      'unit',
      '--coverage',
      '--root',
      app.root,
    ], host.call);

    expect(host.calls.last.arguments, contains('--coverage'));
  });

  test('the whole invocation, end to end', () async {
    final app = appWithTests(tests: _testsBlock);
    final host = testHost(prints: const ['00:01 +1: All tests passed!']);

    final run = await runCarinaTest([
      'test',
      'unit',
      '--root',
      app.root,
    ], host.call);

    expect(run.code, 0, reason: run.out);
    expect(host.argv, [
      'git ls-files --error-unmatch pubspec.lock',
      'flutter pub get --enforce-lockfile',
      'flutter test --no-pub --exclude-tags capture',
    ]);
    final runs = Directory(p.join(app.root, 'test_logs', 'unit')).listSync();
    expect(runs, hasLength(1));
    expect(File(p.join(runs.single.path, 'unit.log')).existsSync(), isTrue);
  });

  test('an interrupt kills the child and exits 130', () async {
    final app = appWithTests(tests: _testsBlock);
    final signals = StreamController<ProcessSignal>();
    addTearDown(signals.close);
    final starter = RecordingProcessStarter(
      (call) => call.arguments.contains('--no-pub')
          ? (
              stdout: const <String>[],
              stderr: const <String>[],
              exitCode: Completer<int>().future,
            )
          : scriptedProcess(),
    );

    final run = startCarinaTest(
      ['test', 'unit', '--root', app.root],
      starter.call,
      signals.stream,
    );
    while (!starter.calls.any((call) => call.arguments.contains('--no-pub'))) {
      await Future<void>.delayed(Duration.zero);
    }
    await Future<void>.delayed(Duration.zero);
    signals.add(ProcessSignal.sigint);

    expect(await run.code, 130);
    // The hung `flutter test`, found by its argv: the kill walk spawns a
    // `pgrep` of its own, so position says nothing.
    final hung = starter.calls.indexWhere(
      (call) => call.arguments.contains('--no-pub'),
    );
    expect(starter.started[hung].killedWith, isNotNull);
  });
}
