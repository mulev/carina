import 'package:path/path.dart' as p;

/// Resolves the paths of a consuming Flutter app from its root directory.
///
/// Every command and every check reads its files through this one resolver, so
/// an app layout is described once rather than joined ad hoc at each call.
class TargetApp {
  /// Points at the app rooted at [root].
  TargetApp.at(this.root);

  /// The app's root directory, as the caller spelled it.
  final String root;

  /// The single source of truth for the app's identity.
  String get carinaYaml => p.join(root, 'carina.yaml');

  /// The app's pubspec.
  String get pubspec => p.join(root, 'pubspec.yaml');

  /// Where the app's Dart sources live.
  String get libDir => p.join(root, 'lib');

  /// The file `carina generate` writes.
  String get generatedConfig => p.join(root, 'lib', 'carina.g.dart');

  /// The Android module's build script, which holds the `applicationId`.
  String get androidGradle =>
      p.join(root, 'android', 'app', 'build.gradle.kts');

  /// The Android manifest, which holds `android:label`.
  String get androidManifest =>
      p.join(root, 'android', 'app', 'src', 'main', 'AndroidManifest.xml');

  /// The iOS bundle's property list, which holds `CFBundleDisplayName`.
  String get iosInfoPlist => p.join(root, 'ios', 'Runner', 'Info.plist');

  /// The Xcode project, which holds every `PRODUCT_BUNDLE_IDENTIFIER`.
  String get iosPbxproj =>
      p.join(root, 'ios', 'Runner.xcodeproj', 'project.pbxproj');

  /// The directory a declared [platform]'s native project lives in.
  String platformDir(String platform) => p.join(root, platform);
}
