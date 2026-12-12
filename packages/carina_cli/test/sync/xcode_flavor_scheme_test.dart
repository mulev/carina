import 'dart:io';

import 'package:carina_cli/src/sync/xcode_flavor_scheme.dart';
import 'package:test/test.dart';

/// The one shared scheme `flutter create` writes.
final _runner = File(
  'test/fixtures/flutter_create_app/ios/Runner.xcodeproj/xcshareddata/'
  'xcschemes/Runner.xcscheme',
).readAsStringSync();

void main() {
  test('every action points at the flavor it is named for', () {
    final scheme = flavorScheme(_runner, flavor: 'fixtures');

    expect(scheme, contains('buildConfiguration = "Debug-fixtures"'));
    expect(scheme, contains('buildConfiguration = "Profile-fixtures"'));
    expect(scheme, contains('buildConfiguration = "Release-fixtures"'));
    expect(scheme, isNot(contains('buildConfiguration = "Debug"')));
    expect(scheme, isNot(contains('buildConfiguration = "Release"')));
    expect(scheme, isNot(contains('buildConfiguration = "Profile"')));
  });

  test('nothing else about the scheme moves', () {
    final scheme = flavorScheme(_runner, flavor: 'prod');

    expect(
      scheme.split('\n').length,
      _runner.split('\n').length,
      reason: 'the scheme is the project\'s own, with five attributes changed',
    );
    expect(scheme, contains('BlueprintName = "Runner"'));
    expect(scheme, contains('BuildableName = "Runner.app"'));
  });
}
