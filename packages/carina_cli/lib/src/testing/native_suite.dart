import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../devices/device_picker.dart';
import '../doctor/target_app.dart';
import '../proc/process_host.dart';
import '../proc/run_log.dart';
import '../proc/suite_runner.dart';
import '../proc/suite_verdict.dart';
import 'dependency_resolution.dart';
import 'gradle_unit_tests.dart';
import 'xctest_suite.dart';

/// The terminal filter for this suite, and only for the terminal.
///
/// The full output always lands in the per-step log; this trims the live view.
/// Gradle and xcodebuild bury the result under build chatter — UP-TO-DATE
/// tasks, code signing, framework copying — so the build and test verdicts are
/// kept along with anything that looks like a failure, and the rest is dropped
/// (`run_native_unit_tests.sh:136-141`).
///
/// Keep-only, which is the opposite polarity to `SuiteRunner.noise` and to
/// phase 4's `tests.noise`: those drop what they match. That is why this is
/// applied through [signalOnly] on the runner's terminal sink rather than
/// passed as `noise:`.
final nativeSignalFilter = RegExp(
  r'BUILD SUCCESSFUL|BUILD FAILED|BUILD SUCCEEDED|FAILURE:|Test Case '
  r'|Test Suite |Executed [0-9]+ test|TEST (SUCCEEDED|FAILED)|\*\* TEST'
  r'|tests? completed|> Task .*FAILED| > .*(PASSED|FAILED|SKIPPED)$'
  r'|error:|[Ee]xception|AssertionError',
);

/// [target], with every line that is not a [nativeSignalFilter] match dropped.
///
/// Close the returned sink before reading [target]: the filter runs on a
/// stream, so the last lines are still in flight until it does.
IOSink signalOnly(IOSink target) {
  final lines = StreamController<List<int>>();
  lines.stream
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .where(nativeSignalFilter.hasMatch)
      .listen(target.writeln);
  return IOSink(lines.sink);
}

/// The label this suite reports under, in logs and in the summary table.
const nativeSuiteLabel = 'Native unit tests';

/// How long a native branch may run before it is killed.
///
/// fablum's native suite passes in 27m 46s with Gradle cache reuse
/// (`test_logs/all_tests/run_20261104_200651/summary.log:24`) and the
/// clean-rebuild form `finalize` uses is longer by an untimed amount, so this
/// is the one suite the 45-minute default would put at risk.
const nativeSuiteTimeout = Duration(minutes: 90);

/// Everything one `carina test native` invocation was asked for.
class NativeSuiteOptions {
  /// Holds one invocation's answers. [hostIsMacOS] and [terminal] default to
  /// the real machine and the real terminal; both are parameters so a suite
  /// can drive the iOS branch on any host and read the live view back.
  /// [dependencies] defaults to this suite's own resolver and is passed in by
  /// a caller that runs several suites, so the tree resolves once per
  /// invocation rather than once per suite.
  NativeSuiteOptions({
    required this.app,
    required this.starter,
    required this.log,
    this.gradleUnitTask = ':app:testDebugUnitTest',
    this.skipAndroid = false,
    this.skipIos = false,
    this.rerun = false,
    this.verbose = false,
    this.parallel = false,
    this.javaHome,
    this.iosDevice,
    this.iosClass,
    this.timeout = nativeSuiteTimeout,
    this.interactive,
    bool? hostIsMacOS,
    IOSink? terminal,
    DependencyResolution? dependencies,
  }) : hostIsMacOS = hostIsMacOS ?? Platform.isMacOS,
       terminal = terminal ?? stdout,
       dependencies = dependencies ?? DependencyResolution(starter: starter);

  /// The app whose native tests run.
  final TargetApp app;

  /// Where every child process comes from.
  final ProcessStarter starter;

  /// This invocation's log directory.
  final RunLog log;

  /// Resolves this app's Dart dependencies, once, for every suite sharing it.
  final DependencyResolution dependencies;

  /// The Gradle task the Android branch runs — `tests.gradle_unit_task`.
  final String gradleUnitTask;

  /// Leave the Android branch out. The only Android skip worth exit 0.
  final bool skipAndroid;

  /// Leave the iOS branch out. The only iOS skip worth exit 0.
  final bool skipIos;

  /// Make Gradle clean and recompile instead of answering UP-TO-DATE.
  final bool rerun;

  /// Stream every line a child prints instead of the signal lines.
  final bool verbose;

  /// Run both branches at once when both are actually running.
  final bool parallel;

  /// The JDK to run Gradle under, instead of detecting one.
  final String? javaHome;

  /// The simulator udid XCTest runs against, instead of picking one.
  final String? iosDevice;

  /// The one XCTest class to run, instead of the whole target.
  final String? iosClass;

  /// Whether a human can pick among several booted simulators; null asks
  /// [hasTty]. A parameter so a suite never reaches the terminal prompt.
  final bool? interactive;

  /// How long either branch's child may run before its tree is killed.
  final Duration timeout;

  /// Whether this host can run XCTest at all.
  final bool hostIsMacOS;

  /// The live view both branches and the summary write to.
  final IOSink terminal;
}

/// Runs the branches this invocation asked for and merges their verdicts.
///
/// Branch logs are created Android first, iOS second, in both modes: `RunLog`
/// merges in creation order, so the transcript is byte-identical whichever
/// branch finishes first (`run_integration_tests.sh:580-583`).
///
/// Parallel only when both branches are actually running — `--parallel` with
/// one platform skipped has nothing to overlap, and serial keeps the live view
/// untagged (`run_integration_tests.sh:588-591`).
///
/// A failing branch neither masks nor short-circuits the other. Fablum runs
/// both and reports both; a native suite that stopped at the first failure
/// would hide the second platform's result for the whole fix cycle.
Future<SuiteVerdict> runNativeSuite(NativeSuiteOptions options) async {
  final started = DateTime.now();
  final blocked = await options.dependencies.resolveOnce(
    appRoot: options.app.root,
  );
  if (blocked != null) return _report([blocked], options, started);

  final parallel = options.parallel && !options.skipAndroid && !options.skipIos;

  // The simulator is chosen before anything is dispatched, as the integration
  // suite chooses its targets: asked inside the iOS branch, the prompt came
  // after the Android tests in serial mode and inside Gradle's output under
  // --parallel.
  final iosDevice =
      options.iosDevice ??
      (options.skipIos || !options.hostIsMacOS
          ? null
          : await pickBootedSimulator(
              app: options.app,
              starter: options.starter,
              interactive: options.interactive ?? hasTty(),
            ));

  // The `--rerun` clean, before anything is dispatched. It deletes
  // `<app>/build`, which the iOS branch also writes into, so it cannot run
  // inside a branch — [runGradleClean] carries the two measurements. Only
  // when the Android branch is actually in this run: cleaning for a branch
  // that will not run costs a minute and surprises whoever is debugging iOS.
  if (options.rerun && !options.skipAndroid) {
    final refused = await _onBranch(
      options,
      options.log,
      (runner) => runGradleClean(
        app: options.app,
        runner: runner,
        starter: options.starter,
        javaHomeOverride: options.javaHome,
      ),
    );
    if (refused != null) return _report([refused], options, started);
  }

  final androidLog = options.log.branch('android');
  final iosLog = options.log.branch('ios');

  // Lazy on purpose. An `async` function starts running at the call, not at
  // the `await`, so building both futures here and awaiting them in order ran
  // both branches concurrently in every mode — `--parallel` switched nothing.
  // Two builds under <app>/build at once is the clash gradle_unit_tests.dart
  // records two measured crashes for.
  Future<SuiteVerdict> android() => options.skipAndroid
      ? Future.value(SuiteVerdict.skipped('Android', '--skip-android'))
      : _onBranch(
          options,
          androidLog,
          (runner) => runGradleUnitTests(
            app: options.app,
            runner: runner,
            starter: options.starter,
            task: options.gradleUnitTask,
            rerun: options.rerun,
            javaHomeOverride: options.javaHome,
            tag: parallel ? '[android] ' : null,
          ),
        );
  Future<SuiteVerdict> ios() => options.skipIos
      ? Future.value(SuiteVerdict.skipped('iOS', '--skip-ios'))
      : _onBranch(
          options,
          iosLog,
          (runner) => runXcTestSuite(
            app: options.app,
            runner: runner,
            starter: options.starter,
            hostIsMacOS: options.hostIsMacOS,
            requestedDevice: iosDevice,
            iosClass: options.iosClass,
            tag: parallel ? '[ios] ' : null,
          ),
        );

  final verdicts = parallel
      ? await Future.wait([android(), ios()])
      : [await android(), await ios()];
  return _report(verdicts, options, started);
}

/// Runs [body] against a runner that logs into [log] and writes its live view
/// through the keep-only filter, which is closed before the verdict is read.
Future<T> _onBranch<T>(
  NativeSuiteOptions options,
  RunLog log,
  Future<T> Function(SuiteRunner runner) body,
) async {
  final filter = options.verbose ? null : signalOnly(options.terminal);
  try {
    return await body(
      SuiteRunner(
        starter: options.starter,
        log: log,
        terminal: filter ?? options.terminal,
        timeout: options.timeout,
      ),
    );
  } finally {
    await filter?.close();
  }
}

/// The suite's verdict, after printing each branch's.
///
/// `mergeVerdicts` is the policy: any failing branch fails the suite, and a
/// suite whose every branch was skipped is a skip rather than a pass — the
/// state an exit code cannot hold, and the one that made
/// `carina test all --skip-android --skip-ios` print `✔ PASS` for a suite
/// that did nothing.
///
/// The summary lines go to the terminal unfiltered: they are this suite's own
/// report rather than a tool's output, and a run whose verdicts the keep-only
/// filter dropped would print nothing at all.
Future<SuiteVerdict> _report(
  List<SuiteVerdict> verdicts,
  NativeSuiteOptions options,
  DateTime started,
) async {
  for (final verdict in verdicts) {
    options.terminal.writeln(verdict.message);
    options.log.summary.writeln(verdict.message);
  }
  await options.log.summary.flush();
  return mergeVerdicts(
    nativeSuiteLabel,
    verdicts,
    duration: DateTime.now().difference(started),
  );
}
