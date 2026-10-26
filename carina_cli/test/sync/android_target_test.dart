import 'dart:io';

import 'package:carina_cli/src/sync/android_target.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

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

    test('a second run produces no writes', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });
  });
}
