import 'dart:io';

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

  /// The app's Flutter pin, which FVM and `subosito/flutter-action` both read.
  String get fvmrc => p.join(root, '.fvmrc');

  /// Where the app's Dart sources live.
  String get libDir => p.join(root, 'lib');

  /// The file `carina generate` writes.
  String get generatedConfig => p.join(root, 'lib', 'carina.g.dart');

  /// Where `carina l10n review` keeps one JSON verdict per locale.
  String get l10nReviewsDir => p.join(root, 'l10n_reviews');

  /// The review file for [locale].
  String l10nReviewFor(String locale) => p.join(l10nReviewsDir, '$locale.json');

  /// The Android module's build script, which holds the `applicationId`.
  String get androidGradle =>
      p.join(root, 'android', 'app', 'build.gradle.kts');

  /// The Android manifest, which holds `android:label`.
  String get androidManifest =>
      p.join(root, 'android', 'app', 'src', 'main', 'AndroidManifest.xml');

  /// The CocoaPods manifest, which maps each build configuration to a build
  /// type. Written by the first iOS build, not by `flutter create`.
  String get iosPodfile => p.join(root, 'ios', 'Podfile');

  /// The shared Xcode scheme named [name], which is how Flutter selects a
  /// flavor's build configurations.
  String iosScheme(String name) => p.join(
    root,
    'ios',
    'Runner.xcodeproj',
    'xcshareddata',
    'xcschemes',
    '$name.xcscheme',
  );

  /// The iOS bundle's property list, which holds `CFBundleDisplayName`.
  String get iosInfoPlist => p.join(root, 'ios', 'Runner', 'Info.plist');

  /// The Xcode project, which holds every `PRODUCT_BUNDLE_IDENTIFIER`.
  String get iosPbxproj =>
      p.join(root, 'ios', 'Runner.xcodeproj', 'project.pbxproj');

  /// The macOS application settings, which hold the product name, the bundle
  /// identifier and the copyright line.
  String get macosAppInfoXcconfig =>
      p.join(root, 'macos', 'Runner', 'Configs', 'AppInfo.xcconfig');

  /// The macOS Xcode project, which holds the test target's bundle id.
  String get macosPbxproj =>
      p.join(root, 'macos', 'Runner.xcodeproj', 'project.pbxproj');

  /// The Windows project file, which names the executable.
  String get windowsCmake => p.join(root, 'windows', 'CMakeLists.txt');

  /// The Windows resource script, which holds the version block Explorer
  /// shows.
  String get windowsResource => p.join(root, 'windows', 'runner', 'Runner.rc');

  /// The Windows entry point, which names the window it creates.
  String get windowsMain => p.join(root, 'windows', 'runner', 'main.cpp');

  /// The Linux project file, which holds the binary name and the GTK
  /// application id.
  String get linuxCmake => p.join(root, 'linux', 'CMakeLists.txt');

  /// The Linux application source, which sets both window titles.
  String get linuxApplication =>
      p.join(root, 'linux', 'runner', 'my_application.cc');

  /// The web entry page, which holds the title and the description.
  String get webIndex => p.join(root, 'web', 'index.html');

  /// The web app manifest, which holds the installable app's names.
  String get webManifest => p.join(root, 'web', 'manifest.json');

  /// Flutter's gen-l10n configuration, which declares where the ARB files
  /// live and which of them is the English template.
  String get l10nYaml => p.join(root, 'l10n.yaml');

  /// The app's locale-review configuration, which `flutter gen-l10n` must
  /// never see: it rejects keys it does not know.
  String get carinaL10nYaml => p.join(root, 'carina_l10n.yaml');

  /// The iOS bundle directory, which holds every `<locale>.lproj`.
  String get iosRunnerDir => p.join(root, 'ios', 'Runner');

  /// Every `ios/Runner/<locale>.lproj` directory that exists.
  ///
  /// Only directories the app already has, because creating one registers a
  /// locale with iOS — a project decision, not identity propagation.
  List<Directory> get iosLprojDirs {
    final runner = Directory(p.join(root, 'ios', 'Runner'));
    if (!runner.existsSync()) return const [];
    return [
      for (final entity in runner.listSync())
        if (entity is Directory && p.extension(entity.path) == '.lproj') entity,
    ];
  }

  /// Every `.github/workflows/*.yml` the app has.
  ///
  /// Only files that are there: an app with no workflows directory has no CI
  /// for a check to read, which is not the same as a CI that disagrees.
  List<String> get workflowFiles {
    final directory = Directory(p.join(root, '.github', 'workflows'));
    if (!directory.existsSync()) return const [];
    return [
      for (final entity in directory.listSync())
        if (entity is File &&
            const {'.yml', '.yaml'}.contains(p.extension(entity.path)))
          entity.path,
    ];
  }

  /// The directory a declared [platform]'s native project lives in.
  String platformDir(String platform) => p.join(root, platform);

  /// The absolute path of the test-rig file at [relative], which is a
  /// brick-relative POSIX path such as `validate` or
  /// `scripts/run_all_tests.sh`.
  String testRigFile(String relative) =>
      p.joinAll([root, ...p.posix.split(relative)]);

  /// The validator runner at the app root.
  String get validateRunner => testRigFile('validate');

  /// Where the app's runner scripts live.
  String get scriptsDir => testRigFile('scripts');
}
