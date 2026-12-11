import '../proc/suite_verdict.dart';
import 'suite_selection.dart';

/// One suite the orchestrator can dispatch.
///
/// [run] is a closure so a skipped suite is never constructed, and so a test
/// can dispatch canned verdicts without an app tree.
typedef SuiteDispatch = ({
  TestSuiteId id,
  bool skipped,
  Future<SuiteVerdict> Function() run,
});

/// Runs [suites] one after another and returns one verdict each.
///
/// Serial on purpose, and that is this epic's resolution of the fablum/brick
/// conflict over `--parallel`: that flag runs a suite's independent platform
/// branches concurrently, while the suites themselves never overlap, because
/// they contend for the same simulator and the same Gradle daemon.
///
/// A failing suite does not stop the ones after it — the default
/// `fablum/scripts/run_all_tests.sh:214-236` ships, and what makes one run
/// tell you everything that is broken instead of the first thing. Pass
/// [failFast] to stop instead; the suites that never got their turn come back
/// as `SuiteVerdict.skipped`, so the summary still shows all three.
Future<List<SuiteVerdict>> runSuites(
  List<SuiteDispatch> suites, {
  required bool failFast,
  required void Function(String line) log,
  bool Function() stopped = _never,
}) async {
  final verdicts = <SuiteVerdict>[];
  var stop = false;
  for (final suite in suites) {
    // `stopped()` is the interrupt. Dart cannot cancel a body that is already
    // running, but it can stop this loop handing the next suite to a host
    // whose signal subscription is already gone — which is how a second
    // Ctrl-C used to orphan a fresh set of children.
    final interrupted = stopped();
    if (suite.skipped || stop || interrupted) {
      // All three are the caller's decision — a flag, the --fail-fast they
      // passed, or the interrupt they sent — so all three are `skipped`,
      // which is not a failure. A suite the environment stopped comes back
      // as `notRun`, from inside the suite.
      final reason = interrupted
          ? 'interrupted'
          : suite.skipped
          ? '--skip'
          : 'fail-fast';
      log('‣ ${suite.id.label} — skipped ($reason)');
      verdicts.add(SuiteVerdict.skipped(suite.id.label, reason));
      continue;
    }
    final verdict = await suite.run();
    verdicts.add(verdict);
    if (verdict.isFailure && failFast) stop = true;
  }
  return verdicts;
}

bool _never() => false;

/// `1` when any suite failed or could not run, `0` otherwise.
///
/// A `skipped` verdict never turns the run red: the caller asked for it. A
/// `notRun` one always does, and that decision is made inside the suite.
int exitCodeFor(List<SuiteVerdict> verdicts) =>
    verdicts.any((verdict) => verdict.isFailure) ? 1 : 0;
