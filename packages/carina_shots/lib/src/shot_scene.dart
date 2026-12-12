import 'package:flutter_test/flutter_test.dart';

import 'shot_catalog.dart';

/// One store screenshot: how to reach its state, and how to leave it.
///
/// `arrange` is called with the app's root screen showing and nothing open,
/// and returns once the screen is final. The harness then waits for images,
/// runs the guards, has the host photograph the device, and calls `restore`.
/// Routes a scene leaves open are popped by the harness, so a scene that only
/// pushed routes restores nothing.
///
/// `F` is the app's own fixture handle. It appears here and on
/// `runShotCapture` and nowhere else, which is what keeps carina out of the
/// app's vocabulary.
class ShotScene<F> {
  /// Binds the scene for shot [id].
  const ShotScene({
    required this.id,
    required this.arrange,
    required this.restore,
  });

  /// A shot id from the contract, e.g. `S01`.
  final String id;

  /// Puts the screen into the state the shot photographs.
  final Future<void> Function(WidgetTester tester, F fixture) arrange;

  /// Undoes state a route pop does not: a search term, an edit mode, an open
  /// audio session.
  final Future<void> Function(WidgetTester tester) restore;
}

/// The scenes that belong on [device], in contract order.
///
/// [only] is a comma-separated id list; empty means every shot the contract
/// lists for the device. Throws [ArgumentError] on a duplicate id — two
/// scenes claiming one shot — and, through [ShotCatalog.byId], [StateError]
/// on an id the contract does not know, so a typo fails the drive at once
/// instead of quietly producing a short run.
///
/// It does not require the contract to be covered: an app registers its
/// scenes one at a time, and the delivery gate reports a shot with no scene
/// as a missing PNG.
List<ShotScene<F>> scenesForDevice<F>(
  List<ShotScene<F>> scenes,
  ShotCatalog catalog,
  String device, {
  String only = '',
}) {
  final wanted = <String>{
    for (final id in only.split(',').map((part) => part.trim()))
      if (id.isNotEmpty) catalog.byId(id).id,
  };
  final seen = <String>{};
  final selected = <ShotScene<F>>[];
  for (final scene in scenes) {
    if (!seen.add(scene.id)) {
      throw ArgumentError.value(
        scene.id,
        'scenes',
        'two scenes claim the same shot id',
      );
    }
    if (wanted.isNotEmpty && !wanted.contains(scene.id)) continue;
    if (catalog.byId(scene.id).devices.contains(device)) selected.add(scene);
  }
  selected.sort((a, b) => a.id.compareTo(b.id));
  return selected;
}
