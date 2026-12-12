import 'dart:io';

import 'package:carina_cli/src/proc/run_log.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

String _appRoot() {
  final workspace = Directory.systemTemp.createTempSync('carina_run_log_');
  addTearDown(() => workspace.deleteSync(recursive: true));
  return workspace.path;
}

RunLog _log(String appRoot, {int processId = 4242}) => RunLog.create(
  appRoot: appRoot,
  kind: 'integration',
  now: DateTime(2026, 11, 6, 21, 4, 9),
  processId: processId,
);

void main() {
  test('the run directory is named for its kind, time and pid', () {
    final appRoot = _appRoot();

    final log = _log(appRoot);

    expect(
      log.directory.path,
      p.join(appRoot, 'test_logs', 'integration', 'run_20261106_210409_4242'),
    );
    expect(log.directory.existsSync(), isTrue);
  });

  test('two runs in the same second get their own directories', () {
    final appRoot = _appRoot();

    final first = _log(appRoot, processId: 11);
    final second = _log(appRoot, processId: 12);

    expect(
      first.directory.path,
      isNot(second.directory.path),
      reason:
          'naming a directory from the timestamp alone lets two runs started '
          'in the same second overwrite each other, which is the collision '
          'run_native_unit_tests.sh:101 ships',
    );
  });

  // The summary file must be open by the time a caller holds the sink. An
  // `openWrite` sink opens on the I/O thread, and a flush with nothing
  // written returns before that open has run. A run directory deleted in
  // that gap (a test's teardown, an interrupted run) then failed the open
  // later, uncaught, as "failed after test completion" on carina_cli CI
  // (PR #6, suite_runner_test). Opening on access moves any failure to
  // where it can be seen.
  test('a summary whose directory is gone fails when it is opened', () {
    final workspace = Directory.systemTemp.createTempSync('carina_run_log_');
    final log = _log(workspace.path);
    workspace.deleteSync(recursive: true);

    expect(() => log.summary, throwsA(isA<FileSystemException>()));
  });

  test('the summary sink writes to summary.log', () async {
    final log = _log(_appRoot());

    log.summary.writeln('▶  Unit tests');
    await log.summary.flush();

    expect(
      File(p.join(log.directory.path, 'summary.log')).readAsStringSync(),
      '▶  Unit tests\n',
    );
  });

  test('fileFor names one child process its own log file', () {
    final log = _log(_appRoot());

    expect(log.fileFor('ios').path, p.join(log.directory.path, 'ios.log'));
  });

  test('a branch writes to its own summary and nowhere else', () async {
    final log = _log(_appRoot());

    final android = log.branch('android');
    final ios = log.branch('ios');
    android.summary.writeln('[android] passed');
    ios.summary.writeln('[ios] FAILED');
    await android.summary.flush();
    await ios.summary.flush();
    await log.summary.flush();

    expect(android.directory.path, log.directory.path);
    expect(
      File(
        p.join(log.directory.path, 'android_summary.log'),
      ).readAsStringSync(),
      '[android] passed\n',
    );
    expect(
      File(p.join(log.directory.path, 'ios_summary.log')).readAsStringSync(),
      '[ios] FAILED\n',
    );
    expect(
      File(p.join(log.directory.path, 'summary.log')).readAsStringSync(),
      isEmpty,
      reason:
          'two concurrent branches interleaved into one summary produce '
          'something nobody can read',
    );
  });

  test('a branch file exists before the branch has logged anything', () {
    final branch = _log(_appRoot()).branch('android');

    expect(
      File(p.join(branch.directory.path, 'android_summary.log')).existsSync(),
      isTrue,
      reason:
          'the deterministic merge needs both files even when a branch '
          'dies before it writes a line',
    );
  });

  test('durations read the way a summary row prints them', () {
    expect(formatDuration(Duration.zero), '0s');
    expect(formatDuration(const Duration(seconds: 47)), '47s');
    expect(formatDuration(const Duration(seconds: 59)), '59s');
    expect(formatDuration(const Duration(seconds: 60)), '1m 0s');
    expect(formatDuration(const Duration(seconds: 127)), '2m 7s');
    expect(formatDuration(const Duration(minutes: 60)), '60m 0s');
    expect(
      formatDuration(const Duration(milliseconds: 1900)),
      '1s',
      reason:
          'whole seconds: the figure is read next to a suite name, not '
          'measured',
    );
  });
}
