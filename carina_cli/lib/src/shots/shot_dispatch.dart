import 'dart:async';

import '../proc/run_log.dart';
import 'shot_device_scan.dart';

/// Runs each resolved profile's capture, one concurrent branch per platform
/// when [parallel] is set.
///
/// Profiles that share a platform stay serial inside their branch: `iphone`
/// and `ipad` build the same Xcode target into
/// `build/ios/Debug-iphonesimulator` with different `--dart-define`s, so
/// running them at once either corrupts the build or hands one simulator the
/// other profile's binary
/// (`fablum/scripts/capture_web_screenshots.sh:431-439`).
///
/// Every branch's lines land in `<log>/<profile>_summary.log`. Run
/// sequentially they are printed as they arrive, the way the shell's `| tee`
/// does; run concurrently they are held back and replayed in [profiles] order
/// once every branch has finished, so the transcript reads the same whichever
/// device was faster (`capture_web_screenshots.sh:452-453,469-479`).
///
/// A failing profile never stops the ones queued behind it — [capture]
/// reports a verdict instead of throwing, which is what the shell buys with
/// the extra subshell at `capture_web_screenshots.sh:449-453`.
///
/// No pid tracking and no kill-tree: the shell needs both because bash defers
/// a signal to a `( … ) &` subshell until its foreground `flutter` returns
/// and sets SIGINT to `SIG_IGN` there outright (`:161-165`). Dart masks
/// nothing — a branch is an awaited future in this process, and Ctrl-C
/// reaches every child directly because they share carina's process group.
Future<bool> dispatchShotProfiles(
  List<ResolvedProfile> profiles, {
  required bool parallel,
  required RunLog log,
  required Future<bool> Function(ResolvedProfile profile) capture,
}) async {
  final transcript = <String, StringBuffer>{
    for (final profile in profiles) profile.key: StringBuffer(),
  };

  Future<bool> branch(List<ResolvedProfile> queue) async {
    var passed = true;
    for (final profile in queue) {
      final lines = transcript[profile.key]!;
      final captured = await runZoned(
        () => capture(profile),
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) {
            lines.writeln(line);
            if (!parallel) parent.print(zone, line);
          },
        ),
      );
      log.fileFor('${profile.key}_summary').writeAsStringSync('$lines');
      // Evaluated capture-first on purpose: a short-circuit would skip the
      // rest of the branch after one failure, and the shell does not —
      // `:453` sets branch_rc=1 and loops on.
      passed = captured && passed;
    }
    return passed;
  }

  if (!parallel) return branch(profiles);

  final branches = <String, List<ResolvedProfile>>{};
  for (final profile in profiles) {
    (branches[profile.platform] ??= []).add(profile);
  }
  final verdicts = await Future.wait(branches.values.map(branch));
  for (final profile in profiles) {
    final lines = '${transcript[profile.key]}'.trimRight();
    if (lines.isNotEmpty) print(lines);
  }
  return !verdicts.contains(false);
}
