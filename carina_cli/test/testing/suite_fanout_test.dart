import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/testing/all_command.dart';
import 'package:carina_cli/src/testing/dependency_resolution.dart';
import 'package:carina_cli/src/testing/suite_fanout.dart';
import 'package:carina_cli/src/testing/suite_selection.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/all_suites_project.dart';
import '../helpers/integration_project.dart';
import '../helpers/recording_process_starter.dart';
import '../helpers/sample_app.dart';

const _phone = fixturePhone;
const _emulator = fixtureEmulator;
const _simulator = fixtureSimulator;

/// The context a run hands the fan-out, with [flags] parsed by the real
/// command: a flag renamed on the command surface fails here rather than in
/// an app's `validators.conf`. The host is a Mac on any machine, because the
/// iOS branch is half of what these cases fan out to.
SuiteContext contextFor(
  List<String> flags,
  TargetApp app,
  RecordingProcessStarter host,
) {
  final args = AllCommand(starter: host.call).argParser.parse(flags);
  return (
    args: args,
    app: app,
    config: configOf(app),
    log: RunLog.create(appRoot: app.root, kind: 'all_tests'),
    dependencies: DependencyResolution(starter: host.call),
    starter: host.call,
    skipped: skippedSuites(args),
    hostIsMacOS: true,
  );
}

void main() {
  test('the three suites are wired in dispatch order', () {
    final host = allSuitesHost();

    final dispatches = suiteDispatches(
      contextFor(const [], allSuitesApp(), host),
    );

    expect(dispatches.map((dispatch) => dispatch.id), TestSuiteId.values);
    expect(dispatches.every((dispatch) => !dispatch.skipped), isTrue);
  });

  test('an excluded suite is marked, not dropped', () {
    final host = allSuitesHost();

    final dispatches = suiteDispatches(
      contextFor(const ['--unit-only'], allSuitesApp(), host),
    );

    // Still three, so the summary keeps a row for every suite.
    expect(dispatches, hasLength(3));
    expect(
      {
        for (final dispatch in dispatches)
          if (dispatch.skipped) dispatch.id,
      },
      {TestSuiteId.native, TestSuiteId.integration},
    );
  });

  test('building the dispatches spawns nothing', () {
    final host = allSuitesHost();

    suiteDispatches(contextFor(const [], allSuitesApp(), host));

    // Every suite is a closure: a skipped one is never constructed, and a
    // test can inspect the table without an app running.
    expect(host.calls, isEmpty);
  });

  group('the flag fan-out', () {
    test('a default run forces the clean Android rebuild', () async {
      final app = allSuitesApp();
      final host = fullHost();

      final run = await runAll(const [], host, app);

      expect(run.code, 0, reason: run.out);
      // Two Gradle calls: the clean prelude, then the task. The clean is
      // hoisted out of the branch because it deletes the directory the iOS
      // branch builds into.
      final gradle = callsTo(host, 'gradlew').toList();
      expect(gradle, hasLength(2));
      expect(gradle.first.arguments, contains('clean'));
      expect(gradle.last.arguments, contains('--rerun-tasks'));
      expect(gradle.last.arguments, isNot(contains('clean')));
    });

    test('--no-rerun reuses the Gradle build cache', () async {
      final app = allSuitesApp();
      final host = fullHost();

      final run = await runAll(const ['--no-rerun'], host, app);

      expect(run.code, 0, reason: run.out);
      final gradle = callsTo(host, 'gradlew').single.arguments;
      expect(gradle, isNot(contains('clean')));
      expect(gradle, isNot(contains('--rerun-tasks')));
    });

    test('--skip-ios reaches the native and integration suites', () async {
      final app = allSuitesApp();
      final host = fullHost();

      final run = await runAll(const ['--skip-ios'], host, app);

      expect(run.code, 0, reason: run.out);
      expect(callsTo(host, 'xcodebuild'), isEmpty);
      // The clean prelude plus the task; `--skip-ios` does not change either.
      expect(callsTo(host, 'gradlew'), hasLength(2));
      expect(
        callsTo(host, 'flutter').map((call) => deviceOf(call.arguments)),
        isNot(contains(_simulator)),
      );
    });

    test('--skip-android reaches the native and integration suites', () async {
      final app = allSuitesApp();
      final host = fullHost();

      final run = await runAll(const ['--skip-android'], host, app);

      expect(run.code, 0, reason: run.out);
      expect(callsTo(host, 'gradlew'), isEmpty);
      expect(callsTo(host, 'xcodebuild'), hasLength(1));
      expect(
        callsTo(host, 'flutter').map((call) => deviceOf(call.arguments)),
        isNot(contains(_phone)),
      );
    });

    test('--ios-class narrows XCTest and reaches no other suite', () async {
      final app = allSuitesApp();
      final host = fullHost();

      final run = await runAll(
        const ['--ios-class', 'HelpSheetTests'],
        host,
        app,
      );

      expect(run.code, 0, reason: run.out);
      expect(
        callsTo(host, 'xcodebuild').single.arguments,
        contains('-only-testing:RunnerTests/HelpSheetTests'),
      );
      for (final call in callsTo(host, 'flutter')) {
        expect(call.arguments, isNot(contains('HelpSheetTests')));
      }
    });

    test('--android-device reaches the integration suite only', () async {
      final app = allSuitesApp();
      final host = fullHost(
        devices: [
          stubDevice(_phone, platform: 'android-arm64'),
          stubDevice(_emulator, platform: 'android-x64', virtual: true),
          stubDevice(_simulator, platform: 'ios', virtual: true),
        ],
      );

      final run = await runAll(
        const ['--android-device', _emulator],
        host,
        app,
      );

      expect(run.code, 0, reason: run.out);
      final targeted = callsTo(
        host,
        'flutter',
      ).map((call) => deviceOf(call.arguments)).whereType<String>();
      expect(targeted, contains(_emulator));
      expect(targeted, isNot(contains(_phone)));
      expect(
        callsTo(host, 'gradlew').last.arguments,
        isNot(contains(_emulator)),
      );
    });

    test('--ios-device reaches both device-bound suites', () async {
      final app = allSuitesApp();
      final host = fullHost();

      final run = await runAll(const ['--ios-device', _simulator], host, app);

      expect(run.code, 0, reason: run.out);
      expect(
        callsTo(host, 'xcodebuild').single.arguments,
        contains('id=$_simulator'),
      );
      expect(
        callsTo(host, 'flutter').map((call) => deviceOf(call.arguments)),
        contains(_simulator),
      );
    });

    test('--clean reaches the integration suite only', () async {
      final app = allSuitesApp();
      final stale =
          File(
              p.join(
                app.root,
                'integration_test',
                'failures',
                'help_sheet.png',
              ),
            )
            ..createSync(recursive: true)
            ..writeAsStringSync('stale');

      final kept = await runAll(const [], fullHost(), app);
      expect(kept.code, 0, reason: kept.out);
      expect(stale.existsSync(), isTrue);

      final cleaned = await runAll(const ['--clean'], fullHost(), app);
      expect(cleaned.code, 0, reason: cleaned.out);
      expect(stale.existsSync(), isFalse);
    });

    test('--parallel branches both device-bound suites', () async {
      final app = allSuitesApp();
      final host = fullHost();

      final run = await runAll(const ['--parallel'], host, app);

      expect(run.code, 0, reason: run.out);
      // The branch tag is the observable: it is set only when a suite runs
      // its platform branches concurrently.
      expect(run.out, contains('[android] '));
      expect(run.out, contains('[ios] '));
    });

    test('a serial run carries no branch tags', () async {
      final app = allSuitesApp();
      final host = fullHost();

      final run = await runAll(const [], host, app);

      expect(run.code, 0, reason: run.out);
      expect(run.out, isNot(contains('[android] ')));
    });

    test('--verbose unfilters the native live view', () async {
      final app = allSuitesApp();
      final host = fullHost();

      final quiet = await runAll(const [], host, app);
      final loud = await runAll(const ['--verbose'], fullHost(), app);

      expect(loud.code, 0, reason: loud.out);
      // The keep-only filter drops the Gradle banner; --verbose turns it off.
      // The integration suite's own Android banner is never filtered, so the
      // task name is what tells the two apart.
      expect(quiet.out, isNot(contains('▶  Android — :app:')));
      expect(loud.out, contains('▶  Android — :app:'));
    });
  });

  test(
    'a device suite hands back its own verdict, not a rebuilt one',
    () async {
      final app = allSuitesApp();
      final host = fullHost();

      final dispatches = suiteDispatches(
        contextFor(const ['--skip-android', '--skip-ios'], app, host),
      );
      final native = await dispatches
          .firstWhere((dispatch) => dispatch.id == TestSuiteId.native)
          .run();

      // A reason cannot survive a trip through an exit code, so its presence
      // is the proof that the suite's own object came through.
      expect(native.isSkipped, isTrue);
      expect(native.isFailure, isFalse);
      expect(native.reason, contains('--skip-android'));
    },
  );
}
