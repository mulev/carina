import 'dart:io';

import 'package:carina_cli/src/sync/android_target.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

/// The JUnit entry the fixture already declares, removed by the cases that
/// need to watch the writer add it back.
const _junitLine = '    testImplementation("junit:junit:4.13.2")\n';

void main() {
  group('AndroidTarget', () {
    const target = AndroidTarget();

    test('is present only when the android directory exists', () {
      final app = copyAppTree();

      expect(target.isPresent(app), isTrue);
      Directory(app.platformDir('android')).deleteSync(recursive: true);
      expect(target.isPresent(app), isFalse);
    });

    test('writes the label, the namespace and the application id', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      expect(
        File(app.androidManifest).readAsStringSync(),
        contains('android:label="Komiro"'),
      );
      final gradle = File(app.androidGradle).readAsStringSync();
      expect(gradle, contains('namespace = "dev.madbunnies.komiro"'));
      expect(gradle, contains('applicationId = "dev.madbunnies.komiro"'));
    });

    test('leaves the manifestPlaceholders line byte-identical', () {
      final app = copyAppTree();
      renameToKomiro(app);
      const placeholder =
          '        manifestPlaceholders["applicationName"] = '
          '"dev.madbunnies.fablum.FablumCarApplication"';
      expect(
        File(app.androidGradle).readAsStringSync().split('\n'),
        contains(placeholder),
      );

      applyChanges(target.apply(app, configOf(app)));

      expect(
        File(app.androidGradle).readAsStringSync().split('\n'),
        contains(placeholder),
      );
    });

    test('the junit line joins the identity rewrite, in one change', () {
      final app = copyAppTree();
      renameToKomiro(app);
      declareFacets(app, 'runners, native');
      editFile(app.androidGradle, _junitLine, '');

      final changes = target.apply(app, configOf(app));

      final gradle = changes.singleWhere((c) => c.path == app.androidGradle);
      expect(gradle.after, contains('junit:junit'));
      expect(gradle.after, contains('applicationId = "dev.madbunnies.komiro"'));
    });

    test(
      'without the native facet the gradle change carries identity only',
      () {
        final app = copyAppTree();
        renameToKomiro(app);
        editFile(app.androidGradle, _junitLine, '');

        final changes = target.apply(app, configOf(app));

        final gradle = changes.singleWhere((c) => c.path == app.androidGradle);
        expect(gradle.after, isNot(contains('junit:junit')));
        expect(
          gradle.after,
          contains('applicationId = "dev.madbunnies.komiro"'),
        );
      },
    );

    test('a second run produces no writes with native declared', () {
      final app = copyAppTree();
      renameToKomiro(app);
      declareFacets(app, 'runners, native');
      editFile(app.androidGradle, _junitLine, '');

      applyChanges(target.apply(app, configOf(app)));

      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });

    test('a second run produces no writes', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });

    test('the integration rig declares the fixture flavors', () {
      final app = copyFlutterCreateApp();
      declareFacets(app, 'runners, integration');

      applyChanges(target.apply(app, configOf(app)));

      final gradle = File(app.androidGradle).readAsStringSync();
      expect(gradle, contains('flavorDimensions += "fixtures"'));
      expect(gradle, contains('create("prod")'));
      expect(gradle, contains('create("fixtures")'));
      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });

    test('an app with no integration rig keeps a flavorless build', () {
      final app = copyFlutterCreateApp();

      applyChanges(target.apply(app, configOf(app)));

      expect(
        File(app.androidGradle).readAsStringSync(),
        isNot(contains('productFlavors')),
      );
    });
  });
}
