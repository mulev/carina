import 'dart:convert';

/// One device a run could use.
class Device {
  /// Holds one already-classified row of `flutter devices --machine`.
  const Device({
    required this.id,
    required this.name,
    required this.targetPlatform,
    required this.isVirtual,
    required this.isRunning,
  });

  /// The id `flutter test -d` and `adb -s` both take.
  final String id;

  /// What the device calls itself, for the listing and the prompt.
  final String name;

  /// The SDK's own platform string — `android-arm64`, `ios`.
  final String targetPlatform;

  /// True for an iOS simulator or an Android emulator.
  final bool isVirtual;

  /// False only for a simulator simctl reports as shut down.
  final bool isRunning;
}

/// `android`, `ios`, or null when no carina suite runs on [targetPlatform].
///
/// A keep-list, not an exclude-list: `darwin-*`, `linux-*`, `windows-*`,
/// `web-javascript`, `fuchsia-*` and `flutter-tester` all fall through, and so
/// does whatever the SDK names next. `carina test`, `carina run` and
/// `carina shots` all drive a mobile device, so a desktop row is noise an
/// auto-pick must never take.
String? deviceFamily(String targetPlatform) {
  if (targetPlatform == 'ios' || targetPlatform.startsWith('ios-')) {
    return 'ios';
  }
  if (targetPlatform == 'android' || targetPlatform.startsWith('android-')) {
    return 'android';
  }
  return null;
}

/// Every mobile device in one `flutter devices --machine` payload.
///
/// [bootedSimulators] holds the udids `xcrun simctl` reported as `Booted` when
/// the run started; a simulator outside it is listed but shut down.
List<Device> parseMachineDevices(
  String devicesJson, {
  Set<String> bootedSimulators = const {},
}) {
  final rows = (jsonDecode(devicesJson) as List<dynamic>)
      .cast<Map<String, dynamic>>();
  final devices = <Device>[];
  for (final row in rows) {
    final target = row['targetPlatform'] as String? ?? '';
    final family = deviceFamily(target);
    if (family == null) continue;
    final id = row['id']! as String;
    final isVirtual = row['emulator'] == true;
    final isSimulator = isVirtual && family == 'ios';
    devices.add(
      Device(
        id: id,
        name: row['name'] as String? ?? id,
        targetPlatform: target,
        isVirtual: isVirtual,
        isRunning: !isSimulator || bootedSimulators.contains(id),
      ),
    );
  }
  return devices;
}
