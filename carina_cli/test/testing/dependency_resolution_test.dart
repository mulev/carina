import 'dart:io';

import 'package:carina_cli/src/proc/suite_verdict.dart';
import 'package:carina_cli/src/testing/dependency_resolution.dart';
import 'package:test/test.dart';

import '../helpers/recording_process_starter.dart';
import '../helpers/testing_project.dart';

/// One resolution, with what a refusal writes to the terminal kept out of
/// this suite's own output — every case reads the verdict instead.
Future<SuiteVerdict?> _resolve(
  DependencyResolution resolution,
  String appRoot,
) => IOOverrides.runZoned(
  () => resolution.resolveOnce(appRoot: appRoot),
  stderr: RecordingStdout.new,
);

List<String> _pubGets(RecordingProcessStarter host) =>
    host.argv.where((call) => call.contains('pub get')).toList();

void main() {
  test('a tracked lock is enforced in the app root', () async {
    final app = appWithTests();
    final host = testHost();

    await _resolve(DependencyResolution(starter: host.call), app.root);

    expect(host.argv.first, 'git ls-files --error-unmatch pubspec.lock');
    expect(_pubGets(host), ['flutter pub get --enforce-lockfile']);
    expect(host.calls.last.workingDirectory, app.root);
  });

  test('a successful enforce clears the caller to run', () async {
    final app = appWithTests();

    final verdict = await _resolve(
      DependencyResolution(starter: testHost().call),
      app.root,
    );

    expect(verdict, isNull);
  });

  test('a failed enforce aborts with its own exit code', () async {
    final app = appWithTests();

    final verdict = await _resolve(
      DependencyResolution(starter: testHost(enforced: 65).call),
      app.root,
    );

    expect(verdict!.isFailure, isTrue);
    expect(verdict.exitCode, 65);
    expect(verdict.reason, contains(app.root));
  });

  test('an untracked lock with nothing resolved refuses to resolve', () async {
    final app = appWithTests(resolved: false);
    final host = testHost(tracked: 1);

    final verdict = await _resolve(
      DependencyResolution(starter: host.call),
      app.root,
    );

    expect(verdict!.isFailure, isTrue);
    expect(verdict.reason, contains(app.root));
    // The whole point of the branch: resolving here rewrites the locks
    // sibling packages track.
    expect(_pubGets(host), isEmpty);
  });

  test('an untracked lock over resolved deps carries on', () async {
    final app = appWithTests();
    final host = testHost(tracked: 1);

    final verdict = await _resolve(
      DependencyResolution(starter: host.call),
      app.root,
    );

    expect(verdict, isNull);
    expect(_pubGets(host), isEmpty);
  });

  test('a tree that is no git repository reads as untracked', () async {
    final app = appWithTests(resolved: false);
    final host = testHost(tracked: 128);

    final verdict = await _resolve(
      DependencyResolution(starter: host.call),
      app.root,
    );

    expect(verdict!.isFailure, isTrue);
    expect(_pubGets(host), isEmpty);
  });

  test('a machine with no git reads as untracked', () async {
    final app = appWithTests(resolved: false);
    final host = testHost(noGit: true);

    final verdict = await _resolve(
      DependencyResolution(starter: host.call),
      app.root,
    );

    expect(verdict!.isFailure, isTrue);
    expect(_pubGets(host), isEmpty);
  });

  // Assertion 2 of `fablum/scripts/selftest_integration_runner.sh:126-128`,
  // which measured 2 when resolution lived inside the per-platform helper.
  test('resolution happens exactly once per invocation', () async {
    final app = appWithTests();
    final host = testHost();
    final resolution = DependencyResolution(starter: host.call);

    await Future.wait([
      _resolve(resolution, app.root),
      _resolve(resolution, app.root),
    ]);
    await _resolve(resolution, app.root);

    expect(_pubGets(host).length, 1);
  });
}
