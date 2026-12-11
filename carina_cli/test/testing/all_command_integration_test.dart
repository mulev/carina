import 'dart:async';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/testing/all_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/all_suites_project.dart';
import '../helpers/integration_project.dart';
import '../helpers/recording_process_starter.dart';
import '../helpers/testing_project.dart';

const _phone = fixturePhone;

/// The standard matrix, named for what every case in this file drives: one
/// phone, one booted simulator, and one knob per suite that can fail.
RecordingProcessStarter matrixHost({
  int gradle = 0,
  int unit = 0,
  bool noJdk = false,
}) => fullHost(gradle: gradle, unit: unit, noJdk: noJdk);

/// The newest `test_logs/all_tests/run_*` directory under [app].
Directory runDirectory(TargetApp app) {
  final base = Directory(p.join(app.root, 'test_logs', 'all_tests'));
  final runs = base.listSync().whereType<Directory>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  return runs.last;
}

void main() {
  test('a full green run dispatches all three suites in order', () async {
    final app = allSuitesApp();
    final host = matrixHost();

    final run = await runAll(const [], host, app);

    expect(run.code, 0, reason: run.out);
    final tools = [for (final call in host.calls) p.basename(call.executable)];
    // Fastest first: the unit suite's `flutter test` lands before Gradle,
    // and the integration suite's device runs land last.
    expect(tools.indexOf('gradlew'), greaterThan(tools.indexOf('flutter')));
    expect(tools.lastIndexOf('flutter'), greaterThan(tools.indexOf('gradlew')));
    expect(run.out, contains('ALL RUN SUITES PASSED'));
  });

  test('the run writes one summary whose last line is the verdict', () async {
    final app = allSuitesApp();

    final run = await runAll(const [], matrixHost(), app);

    expect(run.code, 0, reason: run.out);
    final summary = File(p.join(runDirectory(app).path, 'summary.log'));
    expect(summary.existsSync(), isTrue);
    final lines = summary
        .readAsLinesSync()
        .where((line) => line.trim().isNotEmpty)
        .toList();
    // The header first (fablum :268-269), the verdict last.
    expect(lines.first, contains(app.root));
    expect(lines[1], contains(runDirectory(app).path));
    expect(lines.last, contains('ALL RUN SUITES PASSED'));
    expect(
      lines.where((line) => line.contains('Total wall time')),
      hasLength(1),
    );
  });

  test('a native failure leaves the integration suite running', () async {
    final app = allSuitesApp();
    final host = matrixHost(gradle: 1);

    final run = await runAll(const [], host, app);

    expect(run.code, 1);
    expect(run.out, contains('✘ FAIL'));
    expect(run.out, contains('SUITES FAILED: Native unit tests'));
    expect(
      callsTo(host, 'flutter').map((call) => deviceOf(call.arguments)),
      contains(_phone),
    );
    // The Android branch's own log is in the shared run directory.
    expect(
      File(p.join(runDirectory(app).path, 'android.log')).existsSync(),
      isTrue,
    );
  });

  test('--fail-fast leaves the integration suite unspawned', () async {
    final app = allSuitesApp();
    final host = matrixHost(gradle: 1);

    final run = await runAll(const ['--fail-fast'], host, app);

    expect(run.code, 1);
    expect(run.out, contains('SKIP'));
    expect(run.out, contains('fail-fast'));
    expect(
      callsTo(host, 'flutter').map((call) => deviceOf(call.arguments)),
      isNot(contains(_phone)),
    );
  });

  test('a native suite that cannot run is a failure, never a skip', () async {
    final app = allSuitesApp();

    final run = await runAll(
      const ['--skip-ios'],
      matrixHost(noJdk: true),
      app,
    );

    expect(run.code, 1);
    expect(run.out, contains('no usable JDK'));
    expect(run.out, contains('SUITES FAILED'));
  });

  test('both platforms skipped is two SKIP rows, never two passes', () async {
    final app = allSuitesApp();
    final host = matrixHost();

    final run = await runAll(const ['--skip-android', '--skip-ios'], host, app);

    // The unit suite has no platform branches, so it runs for real and the
    // run is green. The other two did nothing, and a suite that did nothing
    // never passes: that state cannot survive a trip through an exit code,
    // which is why both rows read `✔ PASS` before this phase (`carina-jri`).
    expect(run.code, 0, reason: run.out);
    expect(run.out, contains('✔ PASS  Unit / widget tests'));
    expect(run.out, isNot(contains('✔ PASS  Native unit tests')));
    expect(run.out, isNot(contains('✔ PASS  Integration tests')));
    expect(run.out, contains('‣ SKIP  Native unit tests'));
    expect(run.out, contains('‣ SKIP  Integration tests'));
    expect(run.out, contains('--skip-android'));
    expect(run.out, contains('--skip-ios'));
    expect(
      run.out,
      contains('ALL RUN SUITES PASSED: Unit / widget tests\n'),
      reason: 'the verdict line names what ran, and only the unit suite did',
    );
  });

  group('the argv a validators.conf row freezes', () {
    for (final flags in const [
      <String>[],
      ['--skip-integration', '--no-rerun'],
      ['--parallel'],
    ]) {
      test('carina test all ${flags.join(' ')}'.trim(), () async {
        final app = allSuitesApp();
        final host = matrixHost();

        // The port of `selftest_all_tests_runner.sh:144-162`: every argv a
        // repo's validators.conf passes must parse and dispatch, so a flag
        // renamed in Dart fails here rather than in a repo nobody is editing.
        final run = await runAll(flags, host, app);

        expect(run.code, 0, reason: run.out);
        expect(run.out, contains('ALL RUN SUITES PASSED'));
        // Two Gradle calls when the run cleans — the prelude and the task —
        // and one when `--no-rerun` turns the clean off.
        expect(
          callsTo(host, 'gradlew'),
          hasLength(flags.contains('--no-rerun') ? 1 : 2),
        );
      });
    }
  });

  test('an interrupt kills the children and exits 130', () async {
    final app = allSuitesApp();
    final hang = Completer<int>();
    final starter = RecordingProcessStarter(
      (call) => call.arguments.contains('--no-pub')
          ? (
              stdout: const <String>[],
              stderr: const <String>[],
              exitCode: hang.future,
            )
          : scriptedProcess(),
    );
    final signals = StreamController<ProcessSignal>();
    addTearDown(signals.close);
    final runner = CommandRunner<int>('carina', 'test runner')
      ..argParser.addOption('root', defaultsTo: '.')
      ..addCommand(
        AllCommand(starter: starter.call, interrupts: signals.stream),
      );

    final code = IOOverrides.runZoned(
      () => runZoned(
        () => runner.run(['all', '--unit-only', '--root', app.root]),
        zoneSpecification: ZoneSpecification(print: (_, _, _, _) {}),
      ),
      stdout: RecordingStdout.new,
      stderr: RecordingStdout.new,
    );
    while (!starter.calls.any((call) => call.arguments.contains('--no-pub'))) {
      await Future<void>.delayed(Duration.zero);
    }
    await Future<void>.delayed(Duration.zero);
    signals.add(ProcessSignal.sigint);

    expect(await code, 130);
    // The hung `flutter test`, not the `ps` the kill walk itself spawned.
    final hung = starter.calls.indexWhere(
      (call) => call.arguments.contains('--no-pub'),
    );
    expect(starter.started[hung].killedWith, isNotNull);
  });
}
