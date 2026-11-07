import 'dart:async';
import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/testing/native_suite.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/native_project.dart';
import '../helpers/recording_process_starter.dart';
import '../helpers/testing_project.dart';

/// One run of the suite, with its log directory and terminal kept.
typedef SuiteRun = ({int code, RunLog log, RecordingStdout terminal});

Future<SuiteRun> runSuite(
  TargetApp app,
  RecordingProcessStarter host, {
  String? javaHome,
  bool skipAndroid = false,
  bool skipIos = false,
  bool parallel = false,
  bool verbose = false,
  bool rerun = false,
  String? iosDevice,
  String? iosClass,
  String task = ':app:testDebugUnitTest',
}) async {
  final log = RunLog.create(appRoot: app.root, kind: 'native');
  final terminal = RecordingStdout();
  final code = await runNativeSuite(
    NativeSuiteOptions(
      app: app,
      starter: host.call,
      log: log,
      gradleUnitTask: task,
      javaHome: javaHome,
      skipAndroid: skipAndroid,
      skipIos: skipIos,
      parallel: parallel,
      verbose: verbose,
      rerun: rerun,
      iosDevice: iosDevice,
      iosClass: iosClass,
      hostIsMacOS: true,
      terminal: terminal,
    ),
  );
  return (code: code, log: log, terminal: terminal);
}

void main() {
  test('--skip-android leaves the iOS branch running', () async {
    final host = nativeHost();

    final run = await runSuite(nativeApp(), host, skipAndroid: true);

    expect(run.code, 0, reason: run.terminal.text);
    expect(host.argv.where((call) => call.contains('gradlew')), isEmpty);
    expect(
      host.argv.where((call) => call.startsWith('xcodebuild')),
      hasLength(1),
    );
  });

  test('--skip-ios leaves the Android branch running', () async {
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    final run = await runSuite(nativeApp(), host, javaHome: jdk, skipIos: true);

    expect(run.code, 0, reason: run.terminal.text);
    expect(host.argv.where((call) => call.contains('gradlew')), hasLength(1));
    expect(host.argv.where((call) => call.startsWith('xcodebuild')), isEmpty);
    expect(host.argv.where((call) => call.contains('build ios')), isEmpty);
  });

  test('both skipped exits 0 and runs no suite tool', () async {
    final host = nativeHost();

    final run = await runSuite(
      nativeApp(),
      host,
      skipAndroid: true,
      skipIos: true,
    );

    expect(run.code, 0, reason: run.terminal.text);
    expect(
      host.argv.where(
        (call) =>
            call.contains('gradlew') ||
            call.startsWith('xcodebuild') ||
            call.startsWith('xcrun'),
      ),
      isEmpty,
    );
  });

  test('a failing Android branch does not stop iOS', () async {
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk, gradle: 1);

    final run = await runSuite(nativeApp(), host, javaHome: jdk);

    expect(run.code, 1);
    expect(
      host.argv.where((call) => call.startsWith('xcodebuild')),
      hasLength(1),
    );
  });

  test('a failing iOS branch does not stop Android', () async {
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk, xcodebuild: 1);

    final run = await runSuite(nativeApp(), host, javaHome: jdk);

    expect(run.code, 1);
    expect(host.argv.where((call) => call.contains('gradlew')), hasLength(1));
  });

  test('dependencies are resolved exactly once, parallel included', () async {
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    await runSuite(nativeApp(), host, javaHome: jdk, parallel: true);

    expect(host.argv.where((call) => call.startsWith('git')), hasLength(1));
    expect(host.argv.where((call) => call.contains('pub get')), hasLength(1));
  });

  test('a refused resolution aborts before either branch', () async {
    final host = nativeHost(enforced: 1);
    final stderrSink = RecordingStdout();

    final run = await IOOverrides.runZoned(
      () => runSuite(nativeApp(), host),
      stderr: () => stderrSink,
    );

    expect(run.code, 1);
    expect(
      host.argv.where(
        (call) => call.contains('gradlew') || call.startsWith('xcodebuild'),
      ),
      isEmpty,
    );
    expect(run.terminal.text, contains('NOT RUN'));
  });

  test('every branch has its own log file, dispatched or not', () async {
    // The Android branch never reaches its runner, so nothing it does can
    // create the file. Both exist anyway, because the dispatcher creates them
    // in branch order rather than the branches creating them as they log —
    // which is what makes a merge in creation order deterministic.
    final host = nativeHost();

    final run = await runSuite(nativeApp(wrapper: false), host);

    final android = File(p.join(run.log.directory.path, 'android_summary.log'));
    final ios = File(p.join(run.log.directory.path, 'ios_summary.log'));
    expect(run.code, 1);
    expect(android.readAsStringSync(), isEmpty);
    expect(ios.existsSync(), isTrue);
  });

  test('--parallel overlaps both branches and tags the terminal', () async {
    final jdk = jdkHome();
    // Gradle only exits once xcodebuild has started: a serial dispatch would
    // never get there, so this case cannot pass by accident.
    final started = Completer<void>();
    final host = nativeHost(
      jdk: jdk,
      gradleExit: started.future.then((_) => 0),
      spy: (call) {
        if (call.executable == 'xcodebuild' && !started.isCompleted) {
          started.complete();
        }
      },
    );

    final run = await runSuite(
      nativeApp(),
      host,
      javaHome: jdk,
      parallel: true,
    );

    expect(run.code, 0, reason: run.terminal.text);
    expect(run.terminal.text, contains('[android] '));
    expect(run.terminal.text, contains('[ios] '));
  });

  test('--parallel with a skipped branch tags nothing', () async {
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    final run = await runSuite(
      nativeApp(),
      host,
      javaHome: jdk,
      skipIos: true,
      parallel: true,
    );

    expect(run.code, 0, reason: run.terminal.text);
    expect(run.terminal.text, isNot(contains('[android] ')));
  });

  test(
    'the terminal keeps the signal lines and the log keeps every line',
    () async {
      final jdk = jdkHome();
      final host = nativeHost(
        jdk: jdk,
        gradlePrints: const [
          '> Task :app:compileDebugKotlin UP-TO-DATE',
          'BUILD SUCCESSFUL in 3s',
        ],
      );

      final run = await runSuite(
        nativeApp(),
        host,
        javaHome: jdk,
        skipIos: true,
      );

      expect(run.terminal.text, contains('BUILD SUCCESSFUL in 3s'));
      expect(run.terminal.text, isNot(contains('UP-TO-DATE')));
      final log = File(
        p.join(run.log.directory.path, 'android.log'),
      ).readAsStringSync();
      expect(log, contains('UP-TO-DATE'));
      expect(log, contains('BUILD SUCCESSFUL in 3s'));
    },
  );

  test('--verbose sends every line to the terminal', () async {
    final jdk = jdkHome();
    final host = nativeHost(
      jdk: jdk,
      gradlePrints: const ['> Task :app:compileDebugKotlin UP-TO-DATE'],
    );

    final run = await runSuite(
      nativeApp(),
      host,
      javaHome: jdk,
      skipIos: true,
      verbose: true,
    );

    expect(run.terminal.text, contains('UP-TO-DATE'));
  });

  test('every verdict reaches the summary and the terminal', () async {
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    final run = await runSuite(nativeApp(), host, javaHome: jdk);

    final summary = File(
      p.join(run.log.directory.path, 'summary.log'),
    ).readAsStringSync();
    for (final text in [summary, run.terminal.text]) {
      expect(text, contains('Android'));
      expect(text, contains('iOS'));
    }
  });

  test('--rerun, --ios-device and --ios-class reach the tools', () async {
    const named = 'FFFFFFFF-0000-0000-0000-00000000FFFF';
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk);

    await runSuite(
      nativeApp(),
      host,
      javaHome: jdk,
      rerun: true,
      iosDevice: named,
      iosClass: 'CarPlayMediaIntentHandlerTests',
      task: ':app:testProdDebugUnitTest',
    );

    final gradle = host.calls
        .where((call) => p.basename(call.executable) == 'gradlew')
        .toList();
    // Two invocations, in this order: the clean runs once as a prelude,
    // before either branch starts, because it deletes `<app>/build` and the
    // iOS branch writes there too.
    expect(gradle, hasLength(2));
    expect(gradle.first.arguments, ['clean', '--console=plain']);
    expect(gradle.last.arguments, [
      ':app:testProdDebugUnitTest',
      '--rerun-tasks',
      '--console=plain',
    ]);
    final xcode = host.calls.firstWhere(
      (call) => call.executable == 'xcodebuild',
    );
    expect(xcode.arguments, contains('id=$named'));
    expect(
      xcode.arguments.last,
      '-only-testing:RunnerTests/CarPlayMediaIntentHandlerTests',
    );
  });

  test('--skip-android means no clean either', () async {
    final host = nativeHost();

    final run = await runSuite(
      nativeApp(),
      host,
      skipAndroid: true,
      rerun: true,
    );

    expect(run.code, 0, reason: run.terminal.text);
    // Cleaning for a branch that will not run costs a minute of someone
    // else's iOS debugging session.
    expect(
      host.calls.where((call) => p.basename(call.executable) == 'gradlew'),
      isEmpty,
    );
  });

  test('a clean that failed stops the run before either branch', () async {
    final jdk = jdkHome();
    final host = nativeHost(jdk: jdk, gradle: 1);

    final run = await runSuite(nativeApp(), host, javaHome: jdk, rerun: true);

    expect(run.code, 1);
    expect(run.terminal.text, contains('NOT RUN'));
    expect(run.terminal.text, contains('gradlew clean exited 1'));
    // One Gradle call and no Xcode call: the prelude refused, so neither
    // branch started.
    expect(
      host.calls.where((call) => p.basename(call.executable) == 'gradlew'),
      hasLength(1),
    );
    expect(
      host.calls.where((call) => call.executable == 'xcodebuild'),
      isEmpty,
    );
  });
}
