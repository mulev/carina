import 'dart:io';

import 'target_app.dart';

/// The flavors [app]'s own native project for [platform] declares.
///
/// Read off the tree rather than off `carina.yaml`: a variant exists because
/// Gradle or Xcode declares it, and nothing else decides whether a
/// `--flavor` the tool is handed resolves to a task. Android declares one in
/// `productFlavors`; Flutter builds an iOS or macOS flavor from build
/// configurations named `Debug-<flavor>`, so the configuration names are the
/// declaration there. Every other platform has no flavors at all.
Set<String> declaredFlavors(TargetApp app, String platform) =>
    switch (platform) {
      'android' => _gradleFlavors(_read(app.androidGradle)),
      'ios' => _xcodeFlavors(_read(app.iosPbxproj)),
      'macos' => _xcodeFlavors(_read(app.macosPbxproj)),
      _ => const {},
    };

/// The names declared inside an Android module's `productFlavors { }` block.
///
/// The block is found by brace balance rather than by a regex over the whole
/// script: `signingConfigs` declares `create("release")` in the same syntax,
/// and a signing config is not a flavor.
Set<String> _gradleFlavors(String source) => {
  for (final match in _create.allMatches(_block(source, 'productFlavors')))
    match.group(1)!,
};

/// The flavors an Xcode project declares through its build configurations.
Set<String> _xcodeFlavors(String source) => {
  for (final match in _flavorConfiguration.allMatches(source)) match.group(1)!,
};

/// The body of [source]'s `<name> {` block, or empty when it has none.
String _block(String source, String name) {
  final declaration = RegExp('\\b$name\\s*\\{').firstMatch(source);
  if (declaration == null) return '';
  var depth = 0;
  for (var index = declaration.end - 1; index < source.length; index++) {
    if (source[index] == '{') depth++;
    if (source[index] == '}' && --depth == 0) {
      return source.substring(declaration.end, index);
    }
  }
  return '';
}

String _read(String path) =>
    File(path).existsSync() ? File(path).readAsStringSync() : '';

final _create = RegExp(r'create\("([A-Za-z0-9_]+)"\)');
final _flavorConfiguration = RegExp(
  r'name = "?(?:Debug|Release|Profile)-([A-Za-z0-9_]+)"?;',
);
