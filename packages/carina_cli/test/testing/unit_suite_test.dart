import 'dart:io';

import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/proc/suite_runner.dart';
import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:carina_cli/src/schema/tests_config.dart';
import 'package:carina_cli/src/testing/dependency_resolution.dart';
import 'package:carina_cli/src/testing/unit_suite.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';
import '../helpers/testing_project.dart';

/// One `runUnitSuite` call against the fake process seam [host] answers.
///
/// [resolved] decides whether the tree carries a package config, which with
/// the host's `git ls-files` answer is the pair that picks a resolution
/// branch.
Future<({SuiteVerdict verdict, String terminal, String log})> _runUnit(
  RecordingProcessStarter host, {
  CarinaTestsConfig tests = const CarinaTestsConfig(),
  bool verbose = false,
  bool coverage = false,
  bool resolved = true,
}) async {
  final app = appWithTests(resolved: resolved);
  final log = RunLog.create(appRoot: app.root, kind: 'unit');
  final terminal = RecordingStdout();
  final verdict = await IOOverrides.runZoned(
    () => runUnitSuite(
      appRoot: app.root,
      tests: tests,
      dependencies: DependencyResolution(starter: host.call),
      runner: SuiteRunner(starter: host.call, log: log, terminal: terminal),
      verbose: verbose,
      coverage: coverage,
    ),
    stderr: () => terminal,
  );
  final logFile = log.fileFor('unit');
  return (
    verdict: verdict,
    terminal: terminal.text,
    log: logFile.existsSync() ? logFile.readAsStringSync() : '',
  );
}

/// The arguments of the `flutter test` call, or null when none was made.
List<String>? _testArgv(RecordingProcessStarter host) {
  for (final call in host.calls) {
    if (call.arguments.first == 'test') return call.arguments;
  }
  return null;
}

void main() {
  test('the suite runs with --no-pub, so nothing can rewrite a lock', () async {
    final host = testHost();

    final run = await _runUnit(host);

    expect(_testArgv(host), ['test', '--no-pub']);
    expect(run.verdict.isFailure, isFalse);
    expect(run.verdict.label, unitSuiteLabel);
  });

  test('one excluded tag becomes one --exclude-tags value', () async {
    final host = testHost();

    await _runUnit(
      host,
      tests: const CarinaTestsConfig(excludeTags: ['capture']),
    );

    expect(_testArgv(host), ['test', '--no-pub', '--exclude-tags', 'capture']);
  });

  test('several excluded tags join into one selector', () async {
    final host = testHost();

    await _runUnit(
      host,
      tests: const CarinaTestsConfig(excludeTags: ['capture', 'slow']),
    );

    // One option, because `flutter test` reads the value as a boolean
    // selector rather than collecting repeated flags.
    expect(_testArgv(host), [
      'test',
      '--no-pub',
      '--exclude-tags',
      'capture || slow',
    ]);
  });

  test('no excluded tags adds no argument', () async {
    final host = testHost();

    await _runUnit(host);

    expect(_testArgv(host), isNot(contains('--exclude-tags')));
  });

  test('coverage is written only when it is asked for', () async {
    final asked = testHost();
    final silent = testHost();

    await _runUnit(asked, coverage: true);
    await _runUnit(silent);

    expect(_testArgv(asked), ['test', '--no-pub', '--coverage']);
    expect(_testArgv(silent), isNot(contains('--coverage')));
  });

  test('the noise filter drops terminal lines and keeps log lines', () async {
    final host = testHost(
      prints: const ['🐛 debug line', '00:01 +1: All tests passed!'],
    );

    final run = await _runUnit(
      host,
      tests: CarinaTestsConfig(
        noise: RegExp(r'^(🐛|💡|⚠|\[\[|onPageChanged:)'),
      ),
    );

    expect(run.terminal, contains('All tests passed!'));
    expect(run.terminal, isNot(contains('🐛 debug line')));
    expect(run.log, contains('🐛 debug line'));
    expect(run.log, contains('All tests passed!'));
  });

  test('--verbose leaves the terminal unfiltered', () async {
    final host = testHost(
      prints: const ['🐛 debug line', '00:01 +1: All tests passed!'],
    );

    final run = await _runUnit(
      host,
      tests: CarinaTestsConfig(
        noise: RegExp(r'^(🐛|💡|⚠|\[\[|onPageChanged:)'),
      ),
      verbose: true,
    );

    expect(run.terminal, contains('🐛 debug line'));
    expect(run.log, contains('🐛 debug line'));
  });

  test('a failed resolution aborts before any test runs', () async {
    final host = testHost(tracked: 1);

    final run = await _runUnit(host, resolved: false);

    expect(run.verdict.isFailure, isTrue);
    expect(run.verdict.label, DependencyResolution.label);
    expect(_testArgv(host), isNull);
  });
}
