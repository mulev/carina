import 'dart:convert';
import 'dart:io';

import 'shot_fixture_root.dart';

/// File name of the shot contract inside the staged fixture directory.
const String shotsFixtureName = 'shots.json';

/// One device profile the contract declares: the platform it runs on, and the
/// substring that picks it out of the attached devices.
typedef ShotProfile = ({String platform, String match});

/// One store screenshot the app's contract declares.
class ShotSpec {
  /// Describes the shot [id] as the contract spells it.
  const ShotSpec({
    required this.id,
    required this.slug,
    required this.state,
    required this.devices,
    required this.theme,
    this.optional = false,
  });

  /// The contract id, e.g. `S01`.
  final String id;

  /// The file-name stem a store listing refers to the shot by.
  final String slug;

  /// What the screen shows, in the contract author's own words.
  final String state;

  /// The profile keys this shot is captured on.
  final List<String> devices;

  /// The app theme the shot is captured in.
  final String theme;

  /// True for a shot no listing consumes yet. It is captured like any other,
  /// and the delivery gate leaves it out.
  final bool optional;
}

/// The app's shot contract: which profiles exist, and which shots each one
/// is captured on.
class ShotCatalog {
  const ShotCatalog._(this.profiles, this.shots);

  /// Reads a contract, in declaration order.
  ///
  /// Throws [FormatException] when there is no `profiles` block, or when a
  /// shot names a profile the contract does not declare — a typo there would
  /// otherwise capture nothing for that key and report a complete run.
  factory ShotCatalog.parse(String json) {
    final root = jsonDecode(json) as Map<String, dynamic>;
    final declared = root['profiles'];
    if (declared is! Map<String, dynamic> || declared.isEmpty) {
      throw const FormatException(
        'the contract declares no profiles; carina ships none, so the app '
        'has to say which devices its shots are captured on',
      );
    }
    final profiles = {
      for (final entry in declared.entries)
        entry.key: (
          platform: (entry.value as Map<String, dynamic>)['platform'] as String,
          match: (entry.value as Map<String, dynamic>)['match'] as String,
        ),
    };
    final shots = <ShotSpec>[];
    for (final entry in (root['shots'] as Map<String, dynamic>).entries) {
      final spec = entry.value as Map<String, dynamic>;
      final devices = [
        for (final device in spec['devices'] as List<dynamic>) device as String,
      ];
      for (final device in devices) {
        if (!profiles.containsKey(device)) {
          throw FormatException(
            '${entry.key} is captured on "$device", which the contract does '
            'not declare as a profile',
          );
        }
      }
      shots.add(
        ShotSpec(
          id: entry.key,
          slug: spec['slug'] as String,
          state: spec['state'] as String,
          devices: devices,
          theme: spec['theme'] as String,
          optional: spec['optional'] as bool? ?? false,
        ),
      );
    }
    shots.sort((a, b) => a.id.compareTo(b.id));
    return ShotCatalog._(profiles, shots);
  }

  /// Profile key to the device it is captured on. The app's answer, not
  /// carina's: carina ships no device list.
  final Map<String, ShotProfile> profiles;

  /// Every shot, in contract order.
  final List<ShotSpec> shots;

  /// The shot with [id].
  ///
  /// Throws [StateError] on an unknown id, so a scene registered under a typo
  /// fails the drive instead of being skipped silently.
  ShotSpec byId(String id) => shots.firstWhere(
    (shot) => shot.id == id,
    orElse: () => throw StateError('no shot "$id" in the contract'),
  );

  /// The profiles [id] is captured on.
  List<String> devicesFor(String id) => byId(id).devices;
}

/// Reads the contract from the staged fixture directory.
///
/// Use this on the device; a unit test parses the file from the repo with
/// [ShotCatalog.parse] instead.
Future<ShotCatalog> loadShotCatalog() async => ShotCatalog.parse(
  await File(
    '${(await shotFixtureRoot()).path}/$shotsFixtureName',
  ).readAsString(),
);
