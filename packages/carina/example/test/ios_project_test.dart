@TestOn('mac-os')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every build configuration `Runner` declares. Three plain ones from the
/// Flutter template, two flavors on top of each.
const runnerConfigurations = <String>{
  'Debug',
  'Release',
  'Profile',
  'Debug-prod',
  'Release-prod',
  'Profile-prod',
  'Debug-fixtures',
  'Release-fixtures',
  'Profile-fixtures',
};

/// The package Flutter generates for the plugins that ship a `Package.swift`.
const generatedPackage = 'FlutterGeneratedPluginSwiftPackage';

/// `project.pbxproj` as a map, by way of the plist converter macOS ships.
Map<String, Object?> readProject() {
  const path = 'ios/Runner.xcodeproj/project.pbxproj';
  final result = Process.runSync('plutil', [
    '-convert',
    'json',
    '-o',
    '-',
    path,
  ]);
  if (result.exitCode != 0) {
    fail('plutil could not read $path: ${result.stderr}');
  }
  return jsonDecode(result.stdout as String) as Map<String, Object?>;
}

/// CocoaPods' own rule, from `xcconfig_integrator.rb`: a textual,
/// non-recursive scan of the base configuration file for an include of the
/// configuration's own xcconfig. An include nested one file deeper does not
/// count, which is why every configuration needs its own base file.
bool includesXcconfig(String contents, String basename) => contents
    .split('\n')
    .any(
      (line) =>
          RegExp('^\\s*#include\\??\\s+["\'].*$basename["\']').hasMatch(line),
    );

void main() {
  final project = readProject();
  final objects = project['objects']! as Map<String, Object?>;
  Map<String, Object?> object(String id) =>
      objects[id]! as Map<String, Object?>;

  final root = object(project['rootObject']! as String);
  final runner = (root['targets']! as List<Object?>)
      .map((id) => object(id! as String))
      .firstWhere((target) => target['name'] == 'Runner');

  final buildConfigurations =
      object(
            runner['buildConfigurationList']! as String,
          )['buildConfigurations']!
          as List<Object?>;
  final configurations = {
    for (final id in buildConfigurations)
      object(id! as String)['name']! as String: object(id as String),
  };

  test('the Runner target declares every flavored configuration', () {
    expect(configurations.keys.toSet(), runnerConfigurations);
  });

  test('the project resolves plugins through the generated Swift package', () {
    final references = (root['packageReferences'] as List<Object?>? ?? const [])
        .map((id) => object(id! as String)['relativePath'] as String?)
        .nonNulls;
    expect(
      references,
      contains(contains(generatedPackage)),
      reason: 'no local Swift package reference — SwiftPM is not wired in',
    );

    final products =
        (runner['packageProductDependencies'] as List<Object?>? ?? const [])
            .map((id) => object(id! as String)['productName'] as String?);
    expect(
      products,
      contains(generatedPackage),
      reason:
          'Runner links no Swift package product, so no configuration '
          'of it resolves one',
    );
  });

  group('every shared scheme prepares the Flutter framework first', () {
    for (final scheme in const ['Runner', 'prod', 'fixtures']) {
      test(scheme, () {
        final file = File(
          'ios/Runner.xcodeproj/xcshareddata/xcschemes/$scheme.xcscheme',
        );
        expect(file.existsSync(), isTrue, reason: '${file.path} is missing');
        expect(
          file.readAsStringSync(),
          contains('xcode_backend.sh&quot; prepare'),
          reason:
              'the generated Swift package is written by the prepare '
              'pre-action, so a scheme without it resolves a stale package',
        );
      });
    }
  });

  group('each configuration gets its own Pods base configuration', () {
    final podfile = File('ios/Podfile');

    for (final name in runnerConfigurations) {
      test(name, () {
        final configuration = configurations[name]!;

        final reference =
            configuration['baseConfigurationReference'] as String?;
        expect(reference, isNotNull, reason: '$name has no base configuration');

        final path = object(reference!)['path']! as String;
        final file = File('ios/$path');
        expect(file.existsSync(), isTrue, reason: '${file.path} is missing');

        final contents = file.readAsStringSync();
        expect(
          includesXcconfig(contents, 'Generated.xcconfig'),
          isTrue,
          reason:
              '${file.path} drops Generated.xcconfig, so the build loses '
              'FLUTTER_ROOT',
        );

        if (!podfile.existsSync()) {
          expect(
            contents,
            isNot(contains('Pods-Runner')),
            reason:
                'CocoaPods is gone but ${file.path} still includes a pods '
                'xcconfig',
          );
          return;
        }

        final pods = 'Pods-Runner.${name.toLowerCase()}.xcconfig';
        expect(
          includesXcconfig(contents, pods),
          isTrue,
          reason:
              '${file.path} does not include $pods, which is what makes '
              'pod install warn and what breaks the day $name gets its own pod',
        );
      });
    }
  });
}
