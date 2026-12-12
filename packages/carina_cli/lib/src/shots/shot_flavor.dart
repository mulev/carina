import '../doctor/declared_flavors.dart';
import '../doctor/target_app.dart';
import '../sync/fixture_flavors.dart';

/// The flavor a capture has to name on each of [platforms], by platform.
///
/// A flavored app has no flavorless variant — Gradle emits no `assembleDebug`
/// task once a product flavor exists, and Xcode resolves a flutter flavor
/// through a scheme of that name — so every build, install and drive against
/// such an app has to name one. An app that declares none is driven as it
/// always was, and the entry is null.
///
/// The default is [storeFlavor] because a store screenshot shows the build the
/// store gets: carina's two flavors differ only in the integration fixtures
/// that [fixtureFlavor] gates, and the capture stages its own data onto the
/// device rather than bundling it.
///
/// [override] is `--flavor`, for an app whose flavors are not named carina's
/// way. Without it, an app that declares flavors but no [storeFlavor] is a
/// [FormatException] rather than a guess — the wrong flavor photographs the
/// wrong build.
Map<String, String?> shotFlavors(
  TargetApp app,
  Set<String> platforms, {
  String? override,
}) => {
  for (final platform in platforms)
    platform: _resolve(app, platform, override: override),
};

String? _resolve(TargetApp app, String platform, {String? override}) {
  final declared = declaredFlavors(app, platform);
  if (declared.isEmpty) return override;
  if (override != null) return override;
  if (declared.contains(storeFlavor)) return storeFlavor;
  throw FormatException(
    'this app declares the $platform flavors '
    '${(declared.toList()..sort()).join(', ')}, and none of them is '
    '`$storeFlavor`, so carina cannot tell which build a store screenshot '
    'comes from. Name it with --flavor.',
  );
}
