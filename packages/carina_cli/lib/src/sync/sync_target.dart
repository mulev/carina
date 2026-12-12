import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'sync_report.dart';

/// One native project that carries the app's identity.
///
/// [apply] returns changes rather than performing writes, which is how
/// `--dry-run` costs nothing and how "write only when the bytes differ" lives
/// in one place instead of seven.
abstract interface class SyncTarget {
  /// For the six platform writers, matches an entry in `carina.yaml`'s
  /// `platforms:` list. `PubspecTarget` is not a platform and uses `pubspec`.
  String get id;

  /// Whether this target's project directory exists in [app].
  bool isPresent(TargetApp app);

  /// Computes every change this target would make; writes none.
  ///
  /// Takes the whole [config] rather than its identity, because the pubspec
  /// writer also carries the `icons:` and `splash:` blocks.
  List<SyncChange> apply(TargetApp app, CarinaYaml config);
}
