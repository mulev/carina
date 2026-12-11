import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Plugins carina deliberately ships, with the reason each one is not a
/// vendor choice. Adding a line here is the deliberate act the rule asks for.
const platformPlugins = <String, String>{
  'path_provider': 'One right way to find the OS cache and documents dirs.',
  'shared_preferences': 'One right way to keep a handful of small settings.',
  'url_launcher': 'One right way to hand a URL to the platform browser.',
  'connectivity_plus': 'One right way to ask which interfaces are up.',
  'device_info_plus':
      'The Android SDK level decides which permission to ask for.',
  'permission_handler': 'One right way to raise the OS permission prompt.',
};

/// The platform directories a plugin may ship native code in.
const _platformDirectories = ['android', 'ios', 'macos', 'windows', 'linux'];

void main() {
  final roots = _packageRoots();
  final dependencies = _directDependencies();
  final plugins = <String, List<String>>{
    for (final name in dependencies) name: ?_pluginPlatforms(roots[name]),
  };

  group('carina depends on no vendor plugin', () {
    // Both scans read files rather than a resolved package graph, so a wrong
    // path or a renamed key would make every rule below pass vacuously.
    test('the pubspec scan finds the dependencies carina declares', () {
      expect(dependencies, contains('http'));
      expect(dependencies, contains('path_provider'));
      expect(dependencies, isNot(contains('flutter')));
      for (final name in dependencies) {
        expect(
          roots[name],
          isNotNull,
          reason: '$name is declared but unresolved — run `flutter pub get`.',
        );
      }
    });

    for (final entry in plugins.entries) {
      test('${entry.key} is a platform plugin carina picked on purpose', () {
        expect(
          platformPlugins,
          contains(entry.key),
          reason: _violation(entry.key, entry.value, roots[entry.key]!),
        );
      });
    }

    test('the list names exactly the six plugins the pubspec declares', () {
      expect(
        plugins.keys,
        hasLength(6),
        reason:
            'carina picks six platform plugins; the pubspec declares '
            '${plugins.length} (${plugins.keys.join(', ')}). Either the '
            'scan broke or a plugin moved without this test moving with it.',
      );
      expect(
        platformPlugins.keys.toSet(),
        plugins.keys.toSet(),
        reason:
            'the list and the pubspec disagree. A plugin dropped from the '
            'pubspec is dropped from the list in the same change, or the '
            'list rots into a graveyard of reasons for plugins nobody ships.',
      );
    });
  });
}

/// What the suite prints when [name] is a plugin carina has no business
/// shipping.
String _violation(String name, List<String> platforms, String root) {
  final shipped = _platformDirectories
      .where((directory) => Directory('$root/$directory').existsSync())
      .map((directory) => '$directory/');
  return '''
$name is a Flutter plugin. It registers native code on ${platforms.join(', ')} ${shipped.isEmpty ? '(through its federated implementation packages)' : 'and ships ${shipped.join(' ')}'} in every app that depends on carina, imported or not — GeneratedPluginRegistrant is built from the dependency graph, never from the import graph.

A plugin that binds a vendor or a business model ships as a separate package: carina_firebase and carina_iap are the two that do. A plugin that binds the platform goes on the platformPlugins list at the top of this file, with the reason it is not a vendor choice.''';
}

/// The packages carina declares under `dependencies:`, minus the two that
/// come from the Flutter SDK rather than from pub.
///
/// Direct dependencies only, while the registrant is built from the whole
/// resolved graph — a boundary, not an oversight. The graph holds 27 packages
/// with a `flutter: plugin:` block and the other 21 are federated
/// implementations of the six listed above (`path_provider_android` and the
/// `url_launcher_*`, `shared_preferences_*` and `permission_handler_*`
/// families, plus the `jni` pair `path_provider_android` brings), which is
/// also why the exactly-six assertion needs this scope. The case this misses
/// is a pure-Dart direct dependency that itself depends on a vendor plugin;
/// widening the scan to catch it needs a second allowlist for the federated
/// implementations, and there is nothing to catch yet.
Set<String> _directDependencies() {
  final names = <String>{};
  var inside = false;
  String? current;
  for (final line in File('pubspec.yaml').readAsLinesSync()) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    if (!line.startsWith(' ')) {
      inside = line.startsWith('dependencies:');
      current = null;
      continue;
    }
    if (!inside) continue;
    if (_indent(line) == 2) {
      current = _key(line);
      if (current != null) names.add(current);
    } else if (current != null && line.trimLeft().startsWith('sdk:')) {
      names.remove(current);
    }
  }
  return names;
}

/// Where `flutter pub get` resolved each package in the graph.
///
/// Read from the nearest `.dart_tool/package_config.json` at or above this
/// package, the one Dart tooling itself would use: carina is a member of the
/// repo's pub workspace, so pub writes the shared config at the workspace
/// root and none inside `packages/carina`.
Map<String, String> _packageRoots() {
  var dir = Directory.current.absolute;
  while (!File('${dir.path}/.dart_tool/package_config.json').existsSync()) {
    if (dir.parent.path == dir.path) {
      throw StateError('no .dart_tool/package_config.json — run pub get');
    }
    dir = dir.parent;
  }
  final file = File('${dir.path}/.dart_tool/package_config.json');
  final config = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final base = file.parent.uri;
  return {
    for (final package in config['packages'] as List<dynamic>)
      (package as Map<String, dynamic>)['name'] as String: base
          .resolve(package['rootUri'] as String)
          .toFilePath(),
  };
}

/// The platforms the package at [root] registers native code on, or `null`
/// when it declares no `flutter: plugin:` block and is therefore pure Dart.
///
/// The block is what Flutter's own tooling reads, so it catches a federated
/// plugin such as `in_app_purchase`, whose native code lives in packages it
/// names rather than in directories it ships.
List<String>? _pluginPlatforms(String? root) {
  if (root == null) return null;
  final lines = File('$root/pubspec.yaml').readAsLinesSync();
  final flutterAt = lines.indexWhere((line) => line.startsWith('flutter:'));
  if (flutterAt < 0) return null;
  final section = lines
      .skip(flutterAt + 1)
      .takeWhile((line) => line.trim().isEmpty || line.startsWith(' '))
      .toList();
  if (!section.any((line) => _key(line) == 'plugin')) return null;

  final platformsAt = section.indexWhere((line) => _key(line) == 'platforms');
  if (platformsAt < 0) return const [];
  final depth = _indent(section[platformsAt]) + 2;
  final platforms = <String>[];
  for (final line in section.skip(platformsAt + 1)) {
    if (line.trim().isEmpty) continue;
    if (_indent(line) < depth) break;
    if (_indent(line) == depth) {
      final key = _key(line);
      if (key != null) platforms.add(key);
    }
  }
  return platforms;
}

/// The mapping key [line] opens, or `null` when it opens none.
String? _key(String line) =>
    RegExp(r'^\s*([a-z0-9_]+):').firstMatch(line)?.group(1);

int _indent(String line) => line.length - line.trimLeft().length;
