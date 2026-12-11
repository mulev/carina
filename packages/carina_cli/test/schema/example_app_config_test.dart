/// The `carina.yaml` carina ships as its reference app, parsed.
///
/// `test/schema/carina_yaml_test.dart` and its siblings parse fixtures, so the
/// one app in this repo a developer copies from was never checked against the
/// schema it has to satisfy. Reached by relative path from the package root
/// the suite runs in, the way `test/doctor/example_app_doctor_test.dart:17-33`
/// reaches the same app.
library;

import 'dart:io';

import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:test/test.dart';

void main() {
  const path = '../carina/example/carina.yaml';

  CarinaYaml parseExample() =>
      CarinaYaml.parse(File(path).readAsStringSync(), path: path);

  test('the reference app overrides the two values its project shape forces', () {
    final config = parseExample();

    // The fixture assets are gated on this flavor in pubspec.yaml, so a device
    // build without it cannot load them.
    expect(config.tests.flavor, 'fixtures');
    // Not the ':app:testDebugUnitTest' default: example/android/app/build.gradle.kts
    // declares a flavor dimension, and Gradle emits no flavorless variant once
    // one exists.
    expect(config.tests.gradleUnitTask, ':app:testProdDebugUnitTest');
    // A flavored app whose launch names none fails to produce an .apk.
    expect(config.run.flavor, 'prod');
  });

  test(
    'the reference app inherits the entrypoint and runs nothing through drive',
    () {
      final config = parseExample();

      // The default names a file, not a directory, which is what keeps the
      // 8-hour integration_test/store_assets_test.dart — the `carina shots`
      // capture entrypoint — out of the integration suite.
      expect(
        config.tests.integrationEntrypoint,
        'integration_test/all_tests.dart',
      );
      expect(config.tests.deviceOnly, isEmpty);
    },
  );
}
