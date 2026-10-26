import 'dart:convert';
import 'dart:io';

/// What one profile's delivery produced.
typedef ShotDeliveryResult = ({int copied, List<String> missing});

/// The shots [profile] has to produce for the run to count as complete.
///
/// Optional shots are captured like any other and left out of the gate, which
/// is what `optional` in the contract means. [only] narrows the run to those
/// ids and puts an optional one back under the gate — asking for a shot by
/// name is asking for it.
///
/// Throws [ArgumentError] on an id the contract does not know, before any
/// device is touched.
List<String> expectedShots(
  String contractJson, {
  required String profile,
  List<String> only = const [],
}) {
  final shots =
      (jsonDecode(contractJson) as Map<String, dynamic>)['shots']
          as Map<String, dynamic>;
  for (final id in only) {
    if (!shots.containsKey(id)) {
      throw ArgumentError.value(id, 'only', 'not a shot in the contract');
    }
  }
  final selected = <String>[];
  for (final id in shots.keys.toList()..sort()) {
    final spec = shots[id]! as Map<String, dynamic>;
    if (!(spec['devices'] as List<dynamic>).contains(profile)) continue;
    if (only.isEmpty ? spec['optional'] == true : !only.contains(id)) continue;
    selected.add(id);
  }
  return selected;
}

/// Copies one profile's captures to the output root and names what is absent.
///
/// The destination carries the app version, so two runs of two versions
/// coexist: `<outRoot>/<version>/<locale>/<profile>/<shot>.png`. A zero-byte
/// PNG is a failed capture, not a delivery — it is reported missing and never
/// copied, because an empty file in a store listing is worse than a gap.
ShotDeliveryResult deliverShots({
  required String buildRoot,
  required String profile,
  required String outRoot,
  required String version,
  required List<String> locales,
  required List<String> expected,
}) {
  var copied = 0;
  final missing = <String>[];
  for (final locale in locales) {
    final source = Directory('$buildRoot/$locale/$profile');
    final destination = Directory('$outRoot/$version/$locale/$profile')
      ..createSync(recursive: true);
    for (final file
        in source.existsSync()
            ? source.listSync().whereType<File>()
            : <File>[]) {
      if (file.lengthSync() == 0) continue;
      file.copySync('${destination.path}/${file.uri.pathSegments.last}');
      copied++;
    }
    for (final shot in expected) {
      final captured = File('${source.path}/$shot.png');
      if (!captured.existsSync() || captured.lengthSync() == 0) {
        missing.add('$locale $profile $shot');
      }
    }
  }
  return (copied: copied, missing: missing);
}
