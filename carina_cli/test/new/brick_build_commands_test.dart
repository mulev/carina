import 'dart:io';

import 'package:test/test.dart';

import '../helpers/render_brick.dart';

/// Every build a generated app ships has to name the flavor that app
/// declares — Gradle emits no flavorless variant once one exists — and an
/// app that declares none has to keep building exactly as it did.
void main() {
  test('every build an integration app ships names a flavor', () async {
    final app = await renderBrick(['demo_app', '--integration-tests']);

    final makefile = File('${app.path}/Makefile').readAsStringSync();
    expect(makefile, contains('FLAVOR       := prod'));
    expect(
      makefile,
      contains(
        r'build appbundle --build-number=$(BUILD_NUMBER) $(FLAVOR_FLAG)',
      ),
    );
    expect(
      makefile,
      contains(r'build ipa --build-number=$(BUILD_NUMBER) $(FLAVOR_FLAG)'),
    );
    expect(
      File('${app.path}/scripts/run_native_unit_tests.sh').readAsStringSync(),
      contains('UNIT_TEST_TASK=":app:testProdDebugUnitTest"'),
      reason: 'Gradle drops testDebugUnitTest once a flavor exists',
    );
    expect(
      File('${app.path}/README.md').readAsStringSync(),
      contains('flutter run --flavor prod'),
    );
  });

  test('a flavorless app builds exactly as it did before', () async {
    final app = await renderBrick(['demo_app']);

    final makefile = File('${app.path}/Makefile').readAsStringSync();
    expect(makefile, contains('FLAVOR       :=\n'));
    expect(
      File('${app.path}/scripts/run_native_unit_tests.sh').readAsStringSync(),
      contains('UNIT_TEST_TASK=":app:testDebugUnitTest"'),
    );
    expect(
      File('${app.path}/README.md').readAsStringSync(),
      allOf(contains('flutter run\n'), isNot(contains('Build flavors'))),
    );
  });
}
