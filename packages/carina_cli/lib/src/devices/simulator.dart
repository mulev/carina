import 'dart:convert';

import '../proc/process_host.dart';

/// Everything `xcrun simctl` is asked about a simulator's boot state.
///
/// The snapshot is read once, before any build, and that timing is the point:
/// measured in fablum on 2026-11-04, the runner picked a `Shutdown` simulator,
/// spent 519 seconds on the Xcode build, and `simctl install` then failed with
/// CoreSimulator code 405, "Unable to lookup in current state: Shutdown".
class SimulatorControl {
  /// Spawns through [starter], which a suite replaces to drive this with no
  /// Xcode on the host.
  SimulatorControl({required this._starter});

  final ProcessStarter _starter;
  Set<String>? _known;
  Set<String>? _booted;
  final _bootedByCarina = <String>{};
  Set<String> _wasPreBooted = const {};

  /// The udids simctl reported as `Booted` when this run started.
  Future<Set<String>> booted() async {
    await _snapshot();
    return _booted!;
  }

  /// Every simulator simctl offers, in the order it lists them.
  ///
  /// `flutter devices --device-connection=attached` never reports a shut-down
  /// simulator, so the epic's stopped-virtual tier is unreachable through the
  /// scan on iOS. This is how a suite reaches it: the shell this replaced
  /// listed the same set and asked a human which to boot
  /// (`fablum/scripts/run_native_unit_tests.sh:287-295`), and carina has no
  /// terminal to ask on, so the caller boots the first one it wants.
  ///
  /// Empty on a host without Xcode, like every other reader here.
  Future<List<({String udid, String name})>> available() async {
    final result = await capture(_starter, 'xcrun', [
      'simctl',
      'list',
      'devices',
      'available',
      '--json',
    ]);
    if (result.exitCode != 0) return const [];
    final runtimes =
        (jsonDecode(result.stdout) as Map<String, dynamic>)['devices']
            as Map<String, dynamic>? ??
        const <String, dynamic>{};
    return [
      for (final rows in runtimes.values)
        for (final row in (rows as List<dynamic>).cast<Map<String, dynamic>>())
          if (row['udid'] case final String udid)
            (udid: udid, name: row['name'] as String? ?? udid),
    ];
  }

  /// Whether simctl knows [udid] at all — false for a physical device.
  Future<bool> isSimulator(String udid) async {
    await _snapshot();
    return _known!.contains(udid);
  }

  /// Readies [udid] before any build starts.
  ///
  /// A physical device is not simctl's to boot and passes straight through; an
  /// already-booted simulator returns at once, so nothing is cold-booted
  /// twice; a shut-down one is booted and waited for in the single
  /// `bootstatus -b` call. False only when the simulator refused, so the run
  /// fails rather than spending a build on a device that cannot receive the
  /// app.
  Future<bool> ensureBooted(String udid) async {
    await _snapshot();
    if (!_known!.contains(udid)) return true;
    if (_booted!.contains(udid)) return true;
    final result = await capture(_starter, 'xcrun', [
      'simctl',
      'bootstatus',
      udid,
      '-b',
    ]);
    if (result.exitCode != 0) return false;
    _booted!.add(udid);
    _bootedByCarina.add(udid);
    return true;
  }

  /// Shuts [udid] down.
  ///
  /// The first arm of `run_native_unit_tests.sh:118-121`: a simulator this run
  /// booted is put back down when the suite that needed it is over. False when
  /// simctl refused, which a caller logs and otherwise ignores — a simulator
  /// left up is untidy, not a failed run.
  Future<bool> shutdown(String udid) async {
    final result = await capture(_starter, 'xcrun', [
      'simctl',
      'shutdown',
      udid,
    ]);
    if (result.exitCode != 0) return false;
    _booted?.remove(udid);
    _bootedByCarina.remove(udid);
    return true;
  }

  /// Leaves the simulators in the boot state this run found them in.
  ///
  /// Two cases, both from `run_native_unit_tests.sh:118-133`: a simulator
  /// carina booted is shut down again, and one that was already up when carina
  /// started is re-booted if `xcodebuild` tore it down on its way out.
  Future<void> restore() async {
    for (final udid in {..._bootedByCarina}) {
      await shutdown(udid);
    }
    final stillBooted = (await _read()).booted;
    for (final udid in _wasPreBooted) {
      if (stillBooted.contains(udid)) continue;
      await capture(_starter, 'xcrun', ['simctl', 'boot', udid]);
      await capture(_starter, 'xcrun', ['simctl', 'bootstatus', udid, '-b']);
    }
  }

  Future<void> _snapshot() async {
    if (_known != null) return;
    final state = await _read();
    _known = state.known;
    _booted = state.booted;
    _wasPreBooted = {...state.booted};
  }

  /// Empty on a host without Xcode, which makes every reader above a no-op —
  /// the same fallback `SIM_DEVICES` has at `run_integration_tests.sh:614`.
  Future<({Set<String> known, Set<String> booted})> _read() async {
    final result = await capture(_starter, 'xcrun', [
      'simctl',
      'list',
      'devices',
      '--json',
    ]);
    if (result.exitCode != 0) return (known: <String>{}, booted: <String>{});
    final known = <String>{};
    final booted = <String>{};
    final runtimes =
        (jsonDecode(result.stdout) as Map<String, dynamic>)['devices']
            as Map<String, dynamic>? ??
        const <String, dynamic>{};
    for (final rows in runtimes.values) {
      for (final row in (rows as List<dynamic>).cast<Map<String, dynamic>>()) {
        final udid = row['udid'] as String?;
        if (udid == null) continue;
        known.add(udid);
        if (row['state'] == 'Booted') booted.add(udid);
      }
    }
    return (known: known, booted: booted);
  }
}
