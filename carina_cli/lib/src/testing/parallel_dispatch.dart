import '../proc/run_log.dart';
import '../proc/suite_verdict.dart';

/// One platform's share of a parallel run.
///
/// One branch per platform, never one per device: two Android devices
/// building at once share `build/app/outputs` the same way the two platform
/// branches shared `build/unit_test_assets`, and that shared path is what
/// crashed the tool (`run_integration_tests.sh:432-436`). Within a platform
/// the devices run one after another.
typedef IntegrationBranch = ({
  /// `android` or `ios` — also the name of this branch's summary file.
  String platform,

  /// Runs every target of this platform against its own [RunLog] sink.
  Future<List<SuiteVerdict>> Function(RunLog log) run,
});

/// Runs every branch concurrently and returns every branch's verdicts, in
/// branch order.
///
/// Every branch is always awaited: a failing Android branch must neither mask
/// nor short-circuit iOS (`selftest_integration_runner.sh` assertions 3 and
/// 8). `eagerError: false` is spelled out rather than left to the default,
/// because that default is the whole property being relied on.
///
/// A branch that throws is a failed branch, not an escaped exception — the
/// sibling must still run to completion and the run must still report.
///
/// Child-process reaping on `SIGINT`/`SIGTERM` is `proc/`'s: the processes
/// these branches start are registered with the `ProcessHost` that handed
/// them their starter, as they are created rather than after the whole list
/// is built. Fablum learned that the hard way — a signal arriving while the
/// second subshell was still forking found `CHILD_PIDS` empty and orphaned
/// the first branch (`run_integration_tests.sh:559-566`).
Future<List<SuiteVerdict>> dispatchBranches(
  List<IntegrationBranch> branches,
  RunLog log,
) async {
  // Created here, in list order, before anything starts: RunLog names each
  // branch's summary after the branch, and a branch that dies before it logs
  // anything must still own a file in that set
  // (`run_integration_tests.sh:551-553`).
  final sinks = [for (final branch in branches) log.branch(branch.platform)];
  final results = await Future.wait([
    for (var i = 0; i < branches.length; i++) _guarded(branches[i], sinks[i]),
  ], eagerError: false);
  for (var i = 0; i < branches.length; i++) {
    // Closed, not flushed: nothing writes to a branch sink after its branch
    // returns, and `flush` on a sink that never wrote can complete before
    // the file under it has even opened, leaving that open to land after the
    // caller has moved on — or deleted the run directory.
    await sinks[i].summary.close();
    if (results[i].any((verdict) => verdict.isFailure)) {
      log.summary.writeln('${branches[i].platform} suite failed.');
    }
  }
  return [for (final branch in results) ...branch];
}

/// [branch] against its own sink, with a throw recorded as a branch that did
/// not run — a failure that produced no result, which is what `notRun` is.
///
/// `catchError` cannot do this job: a branch whose body only ever throws has
/// the runtime type `Future<Never>`, and `catchError`'s handler must return
/// that type — so returning a list from it fails at runtime, not at compile
/// time.
Future<List<SuiteVerdict>> _guarded(
  IntegrationBranch branch,
  RunLog sink,
) async {
  try {
    return await branch.run(sink);
  } on Object catch (error) {
    sink.summary.writeln('  ${branch.platform} branch: $error');
    return [SuiteVerdict.notRun(branch.platform, 'branch crashed: $error')];
  }
}
