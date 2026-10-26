import 'dart:convert';

/// One device profile the app's contract declares.
///
/// Read here rather than imported from `carina_shots`: that package depends
/// on `flutter_test`, and `carina_cli` stays pure Dart so
/// `dart pub global activate` never resolves the Flutter SDK. The two sides
/// share the file format, not a library.
typedef ShotProfile = ({String platform, String match});

/// One profile with the device it will be captured on.
typedef ResolvedProfile = ({String key, String deviceId, String platform});

/// What a scan found for the profiles it was given.
class ScanResult {
  /// Pairs [resolved] profiles with the reasons the rest are [unresolved].
  const ScanResult(this.resolved, this.unresolved);

  /// One device per profile, in the contract's declaration order.
  final List<ResolvedProfile> resolved;

  /// Profile key to why no device was taken for it.
  final Map<String, String> unresolved;
}

/// The `profiles` block of a shot contract, in declaration order.
///
/// Throws [FormatException] when there is none: carina ships no device list,
/// so an app that declares none has said nothing about what to capture on.
Map<String, ShotProfile> parseProfiles(String contractJson) {
  final declared =
      (jsonDecode(contractJson) as Map<String, dynamic>)['profiles'];
  if (declared is! Map<String, dynamic> || declared.isEmpty) {
    throw const FormatException(
      'the contract declares no profiles; add a "profiles" block naming the '
      'platform and the device each profile is captured on',
    );
  }
  return {
    for (final entry in declared.entries)
      entry.key: (
        platform: (entry.value as Map<String, dynamic>)['platform'] as String,
        match: (entry.value as Map<String, dynamic>)['match'] as String,
      ),
  };
}

/// One attached device per profile, from `flutter devices --machine`.
///
/// [explicit] holds `--device key=id` overrides, which win over the scan and
/// skip every check below — the user named that device on purpose.
///
/// A profile with no device, with several, or with a physical iOS device is
/// returned in [ScanResult.unresolved] rather than thrown, so one run can
/// report every gap instead of one per attempt.
ScanResult resolveProfiles(
  Map<String, ShotProfile> profiles,
  String devicesJson, {
  Map<String, String> explicit = const {},
}) {
  final devices = (jsonDecode(devicesJson) as List<dynamic>)
      .cast<Map<String, dynamic>>();
  final resolved = <ResolvedProfile>[];
  final unresolved = <String, String>{};

  for (final entry in profiles.entries) {
    final pinned = explicit[entry.key];
    if (pinned != null) {
      resolved.add((
        key: entry.key,
        deviceId: pinned,
        platform: entry.value.platform,
      ));
      continue;
    }

    final matches = [
      for (final device in devices)
        if (_matches(device, entry.value)) device,
    ];
    if (matches.isEmpty) {
      unresolved[entry.key] =
          'no device matching "${entry.value.match}" on '
          '${entry.value.platform}';
      continue;
    }
    if (matches.length > 1) {
      unresolved[entry.key] =
          '${matches.length} devices match "${entry.value.match}": '
          '${matches.map((device) => device['id']).join(', ')}. '
          'Pass --device ${entry.key}=<id>.';
      continue;
    }
    final device = matches.single;
    // simctl status_bar exists for simulators only, so a physical iOS device
    // cannot produce a 9:41 status bar. Refuse rather than capture a wrong one.
    if (entry.value.platform == 'ios' && device['emulator'] != true) {
      unresolved[entry.key] =
          '${device['name']} is a physical iOS device and its status bar '
          'cannot be overridden. Use a simulator.';
      continue;
    }
    resolved.add((
      key: entry.key,
      deviceId: device['id']! as String,
      platform: entry.value.platform,
    ));
  }

  return ScanResult(resolved, unresolved);
}

/// Whether [device] is the one [profile] names.
///
/// The platform picks the family — `android-arm64` is android — and the match
/// is a case-insensitive substring of the whole row, which is how `android`
/// finds an emulator whose name is `sdk gphone64 arm64`.
bool _matches(Map<String, dynamic> device, ShotProfile profile) {
  final platform = device['targetPlatform'] as String? ?? '';
  if (!platform.startsWith(profile.platform)) return false;
  final row = '${device['name']} ${device['id']} $platform'.toLowerCase();
  return row.contains(profile.match.toLowerCase());
}
