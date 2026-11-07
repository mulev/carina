import 'dart:convert';

import '../devices/device.dart';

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

/// One attached device per profile, out of the devices a scan found.
///
/// [devices] is `DeviceScan.attached`'s answer: mobile rows only, and
/// attached only, so a wirelessly paired iPhone — listed by `flutter
/// devices` and never reliably drivable — reaches no profile. That is the
/// port of the shell's `--device-connection=attached` plus its
/// `grep -q '(wireless)' && continue`
/// (`fablum/scripts/capture_web_screenshots.sh:183,189`).
///
/// [explicit] holds `--device key=id` overrides, which win over the scan and
/// skip every check below — the user named that device on purpose.
///
/// [choose] answers a profile that several devices match, and is supplied
/// only when there is a terminal to ask on. A callback rather than a direct
/// `pickDevice` call so this stays a pure function over a device list. With
/// no chooser the profile stays unresolved: `carina shots` publishes what it
/// produces, store screenshots are filed by device size, and an unattended
/// run that silently takes an iPhone SE when the listing wants an iPhone 16
/// Pro is a green run whose artifacts the store rejects. Fablum takes the
/// first device there (`:210-213`); this is the deliberate half carina does
/// not copy.
///
/// A profile with no device, with several it cannot choose between, or with
/// a physical iOS device is returned in [ScanResult.unresolved] rather than
/// thrown, so one run can report every gap instead of one per attempt.
ScanResult resolveProfiles(
  Map<String, ShotProfile> profiles,
  List<Device> devices, {
  Map<String, String> explicit = const {},
  Device? Function(String profile, List<Device> matches)? choose,
}) {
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
    var matched = matches.first;
    if (matches.length > 1) {
      final chosen = choose?.call(entry.key, matches);
      if (chosen == null) {
        unresolved[entry.key] =
            '${matches.length} devices match "${entry.value.match}": '
            '${matches.map((device) => device.id).join(', ')}. '
            'Pass --device ${entry.key}=<id>.';
        continue;
      }
      matched = chosen;
    }
    // simctl status_bar exists for simulators only, so a physical iOS device
    // cannot produce a 9:41 status bar. Refuse rather than capture a wrong
    // one — including when the chooser picked it, because what the shot is
    // worth does not depend on who named the device. This is the one place
    // the epic's physical-devices-first rule is inverted: everywhere else a
    // connected phone exercises real GPU, storage and permission behaviour,
    // and here the shot's correctness depends on a capability only a
    // simulator has.
    if (entry.value.platform == 'ios' && !matched.isVirtual) {
      unresolved[entry.key] =
          '${matched.name} is a physical iOS device and its status bar '
          'cannot be overridden. Use a simulator.';
      continue;
    }
    resolved.add((
      key: entry.key,
      deviceId: matched.id,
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
bool _matches(Device device, ShotProfile profile) {
  if (!device.targetPlatform.startsWith(profile.platform)) return false;
  final row = '${device.name} ${device.id} ${device.targetPlatform}'
      .toLowerCase();
  return row.contains(profile.match.toLowerCase());
}
