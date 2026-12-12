import 'dart:io';

import 'package:carina_cli/src/sync/xcode_flavor_configurations.dart';
import 'package:test/test.dart';

/// The project `flutter create` writes: three build configurations in each of
/// its three configuration lists, and no flavor anywhere.
final _created = File(
  'test/fixtures/flutter_create_app/ios/Runner.xcodeproj/project.pbxproj',
).readAsStringSync();

void main() {
  test('each plain configuration gains one copy per flavor', () {
    final rewritten = addFlavorConfigurations(_created)!;

    for (final mode in ['Debug', 'Release', 'Profile']) {
      for (final flavor in ['prod', 'fixtures']) {
        expect(
          RegExp('name = "$mode-$flavor";').allMatches(rewritten),
          hasLength(3),
          reason: '$mode-$flavor belongs in all three configuration lists',
        );
      }
    }
  });

  test('the plain configurations stay, so a flavorless build still works', () {
    final rewritten = addFlavorConfigurations(_created)!;

    for (final mode in ['Debug', 'Release', 'Profile']) {
      expect(RegExp('name = $mode;').allMatches(rewritten), hasLength(3));
    }
  });

  test('every new configuration is listed by the list it belongs to', () {
    final rewritten = addFlavorConfigurations(_created)!;

    final lists = RegExp(
      r'buildConfigurations = \(([^)]*)\)',
    ).allMatches(rewritten).map((match) => match.group(1)!).toList();
    expect(lists, hasLength(3));
    for (final list in lists) {
      expect(RegExp(r'[0-9A-F]{24} /\* ').allMatches(list), hasLength(9));
      for (final name in ['Debug-prod', 'Debug-fixtures', 'Release-prod']) {
        expect(list, contains('/* $name */'));
      }
    }
  });

  test('every object identifier in the project stays unique', () {
    final rewritten = addFlavorConfigurations(_created)!;

    final ids = RegExp(
      r'^\t\t([0-9A-F]{24}) /\* ',
      multiLine: true,
    ).allMatches(rewritten).map((match) => match.group(1)!).toList();
    expect(ids.toSet(), hasLength(ids.length));
  });

  test('each copy keeps its original base configuration reference', () {
    final rewritten = addFlavorConfigurations(_created)!;

    expect(
      'baseConfigurationReference'.allMatches(rewritten).length,
      'baseConfigurationReference'.allMatches(_created).length * 3,
    );
  });

  test('a project that already declares the flavors is left alone', () {
    expect(addFlavorConfigurations(addFlavorConfigurations(_created)!), isNull);
  });

  test('a file with no build configurations at all is left alone', () {
    expect(addFlavorConfigurations('// not a project\n'), isNull);
  });
}
