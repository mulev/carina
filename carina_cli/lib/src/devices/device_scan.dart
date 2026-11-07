import '../new/flutter_toolchain.dart';
import '../proc/process_host.dart';
import '../proc/tool_paths.dart';
import 'device.dart';
import 'simulator.dart';

/// The attached mobile devices one carina run may use.
///
/// Scans once. A second scan mid-run would let the device set change under a
/// suite that already decided what it was running on.
class DeviceScan {
  /// Scans through [starter]. [simulators] is injectable so a suite can drive
  /// a whole command on a host with no Xcode.
  DeviceScan({required ProcessStarter starter, SimulatorControl? simulators})
    : _starter = starter,
      _simulators = simulators ?? SimulatorControl(starter: starter);

  final ProcessStarter _starter;
  final SimulatorControl _simulators;
  List<Device>? _cached;

  /// Every attached mobile device of the app at [appRoot].
  ///
  /// Throws [ToolchainFailure] when `flutter devices` itself failed: an
  /// unreadable device list is an environment failure, never an empty one.
  ///
  /// Wireless devices are left unasked for rather than filtered out: the
  /// machine payload carries no connection field, so
  /// `--device-connection=attached` is the port of fablum's
  /// `grep -q '(wireless)' && continue` (`run_integration_tests.sh:241`).
  Future<List<Device>> attached({required String appRoot}) async =>
      _cached ??= await _scan(appRoot);

  /// Drops the cache so the next [attached] call scans again.
  ///
  /// One caller: the explicit-AVD path, after carina started an emulator. That
  /// device did not exist during the first scan, so the rule it breaks never
  /// applied to it.
  void invalidate() => _cached = null;

  Future<List<Device>> _scan(String appRoot) async {
    final result = await capture(_starter, toolPath('flutter', appRoot), const [
      'devices',
      '--machine',
      '--device-connection=attached',
    ], workingDirectory: appRoot);
    if (result.exitCode != 0) {
      throw ToolchainFailure(
        'flutter devices --machine',
        result.exitCode,
        result.stderr,
      );
    }
    return parseMachineDevices(
      result.stdout,
      bootedSimulators: await _simulators.booted(),
    );
  }
}
