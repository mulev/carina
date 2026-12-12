import 'dart:async';
import 'dart:convert';

import '../proc/detached_process.dart';
import '../proc/process_host.dart';

/// Android AVDs, listed and started.
///
/// New capability, not a port: fablum takes whatever emulator is already
/// running and reports "no device found" otherwise
/// (`run_integration_tests.sh:619-626`). Written conservatively — carina
/// starts an AVD only when a caller named it, and never shuts one down
/// afterwards, because a developer's emulator outliving a test run is the
/// behaviour nobody complains about.
class EmulatorControl {
  /// [starter] spawns the probes this reads answers from. [detached] starts
  /// the emulator itself, which has to outlive the run — see
  /// `proc/detached_process.dart`. [bootTimeout] and [poll] are injected so a
  /// suite proves the deadline without waiting on one.
  EmulatorControl({
    required this._starter,
    this._detached = startDetached,
    this._bootTimeout = const Duration(minutes: 3),
    this._poll = const Duration(seconds: 2),
  });

  final ProcessStarter _starter;
  final DetachedSpawn _detached;
  final Duration _bootTimeout;
  final Duration _poll;
  final _serials = <String, String>{};

  /// Every AVD on this machine, running or not.
  ///
  /// Empty when the Android SDK's `emulator` is not on PATH — a listing gap,
  /// not a failure; a run that needs a device still fails at the pick.
  Future<List<String>> avdNames() async {
    final result = await capture(_starter, 'emulator', const ['-list-avds']);
    if (result.exitCode != 0) return const [];
    return [
      for (final line in const LineSplitter().convert(result.stdout))
        if (line.trim().isNotEmpty) line.trim(),
    ];
  }

  /// The adb serial [idOrAvd] ended up on, once [ensureRunning] has run.
  ///
  /// An AVD comes up on a serial nobody knows in advance, and the caller has
  /// to pass that serial to `flutter test -d`.
  String? serialFor(String idOrAvd) => _serials[idOrAvd];

  /// Makes sure [idOrAvd] is attached and finished booting.
  ///
  /// An id already in `adb devices` is left alone. An AVD name is started,
  /// waited for, and recorded in [serialFor]. False when no AVD by that name
  /// exists, or when it never reported `sys.boot_completed` in time.
  Future<bool> ensureRunning(String idOrAvd) async {
    final before = await _attachedSerials();
    if (before.contains(idOrAvd)) {
      _serials[idOrAvd] = idOrAvd;
      return true;
    }
    if (!(await avdNames()).contains(idOrAvd)) return false;

    // Detached, with no pipes. A tracked child would need its streams
    // drained, and a drain subscription keeps the Dart VM alive — the
    // command would print its summary and hang until someone closed the
    // emulator window. Leaving the pipes unread is worse: the emulator
    // blocks once the buffer fills. Its log is its own business; this run
    // only needs the serial `adb` reports.
    await _detached('emulator', ['-avd', idOrAvd]);

    final serial = await _awaitNewSerial(before);
    if (serial == null) return false;
    if (!await _awaitAttached(serial)) return false;
    if (!await _awaitBootCompleted(serial)) return false;
    _serials[idOrAvd] = serial;
    return true;
  }

  Future<Set<String>> _attachedSerials() async {
    final result = await capture(_starter, 'adb', const ['devices']);
    return {
      for (final line in const LineSplitter().convert(result.stdout))
        if (line.contains('\tdevice') || line.contains('\toffline'))
          line.split('\t').first.trim(),
    };
  }

  /// The serial that appeared after the spawn, or null at the deadline.
  Future<String?> _awaitNewSerial(Set<String> before) async {
    final deadline = DateTime.now().add(_bootTimeout);
    while (DateTime.now().isBefore(deadline)) {
      final fresh = (await _attachedSerials()).difference(before);
      if (fresh.isNotEmpty) return fresh.first;
      await Future<void>.delayed(_poll);
    }
    return null;
  }

  /// `adb wait-for-device` never returns on its own, so it is spawned rather
  /// than captured: the handle is what makes the timeout possible.
  Future<bool> _awaitAttached(String serial) async {
    final child = await _starter('adb', ['-s', serial, 'wait-for-device']);
    try {
      return await child.exitCode.timeout(_bootTimeout) == 0;
    } on TimeoutException {
      child.kill();
      return false;
    }
  }

  /// An emulator that is attached but still booting accepts an install and
  /// then fails it, so the property is polled rather than assumed.
  Future<bool> _awaitBootCompleted(String serial) async {
    final deadline = DateTime.now().add(_bootTimeout);
    while (DateTime.now().isBefore(deadline)) {
      final result = await capture(_starter, 'adb', [
        '-s',
        serial,
        'shell',
        'getprop',
        'sys.boot_completed',
      ]);
      if (result.stdout.trim() == '1') return true;
      await Future<void>.delayed(_poll);
    }
    return false;
  }
}
