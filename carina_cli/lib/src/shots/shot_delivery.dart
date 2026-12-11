import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// What one profile's delivery produced.
typedef ShotDeliveryResult = ({int copied, List<ShotLocaleDelivery> locales});

/// One locale's share of a profile's gate.
typedef ShotLocaleDelivery = ({
  String locale,
  int found,
  int total,
  List<String> missing,
});

/// The directory name a delivery uses for [version].
///
/// `carina.yaml` allows `1.2.0+3`, and the `+3` half is the store's build
/// number, not the version a listing is filed under. Fablum strips it the
/// same way (`fablum/scripts/capture_web_screenshots.sh:113`); a `+` in a
/// path also has to be escaped by everything that later serves the tree over
/// HTTP.
String shotVersionDirectory(String version) => version.split('+').first;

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
///
/// The copy walks the locale directories that exist under [buildRoot] rather
/// than the reported [locales], which is what makes a delivery after a failed
/// drive possible: there is no report to read locales from, and everything
/// under the build root was deleted before the capture started
/// (`capture_web_screenshots.sh:337-353`). The gate reads [locales], so an
/// empty list gates nothing.
ShotDeliveryResult deliverShots({
  required String buildRoot,
  required String profile,
  required String outRoot,
  required String version,
  required List<String> locales,
  required List<String> expected,
}) {
  var copied = 0;
  final root = Directory(buildRoot);
  for (final directory
      in root.existsSync()
          ? root.listSync().whereType<Directory>()
          : <Directory>[]) {
    final source = Directory(p.join(directory.path, profile));
    if (!source.existsSync()) continue;
    final destination = Directory(
      p.join(
        outRoot,
        shotVersionDirectory(version),
        p.basename(directory.path),
        profile,
      ),
    )..createSync(recursive: true);
    for (final file in source.listSync().whereType<File>()) {
      if (file.lengthSync() == 0) continue;
      file.copySync(p.join(destination.path, p.basename(file.path)));
      copied++;
    }
  }

  final delivered = <ShotLocaleDelivery>[];
  for (final locale in locales) {
    final missing = <String>[];
    for (final shot in expected) {
      final captured = File('$buildRoot/$locale/$profile/$shot.png');
      if (!captured.existsSync() || captured.lengthSync() == 0) {
        missing.add(shot);
      }
    }
    delivered.add((
      locale: locale,
      found: expected.length - missing.length,
      total: expected.length,
      missing: missing,
    ));
  }
  return (copied: copied, locales: delivered);
}
