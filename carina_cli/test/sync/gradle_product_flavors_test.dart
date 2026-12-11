import 'dart:io';

import 'package:carina_cli/src/sync/gradle_product_flavors.dart';
import 'package:test/test.dart';

/// The Kotlin build script `flutter create` writes, which is what every
/// generated app starts from.
final _created = File(
  'test/fixtures/flutter_create_app/android/app/build.gradle.kts',
).readAsStringSync();

void main() {
  test('the flavor pair is declared inside the android block', () {
    final rewritten = addProductFlavors(_created)!;

    expect(rewritten, contains('flavorDimensions += "fixtures"'));
    expect(rewritten, contains('create("prod")'));
    expect(rewritten, contains('create("fixtures")'));
    expect(
      rewritten.indexOf('productFlavors'),
      greaterThan(rewritten.indexOf('android {')),
    );
    expect(
      rewritten.indexOf('productFlavors'),
      lessThan(rewritten.indexOf('buildTypes {')),
    );
  });

  test('everything the script already said is still there', () {
    final rewritten = addProductFlavors(_created)!;

    for (final line in _created.split('\n')) {
      expect(rewritten, contains(line));
    }
  });

  test('a script that already declares flavors is left alone', () {
    expect(addProductFlavors(addProductFlavors(_created)!), isNull);
  });

  test('a script with no android block is left alone', () {
    expect(addProductFlavors('plugins {\n    id("x")\n}\n'), isNull);
  });
}
