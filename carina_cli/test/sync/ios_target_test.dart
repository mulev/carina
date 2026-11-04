import 'dart:io';

import 'package:carina_cli/src/sync/ios_target.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  group('IosTarget', () {
    const target = IosTarget();

    test('is present only when the ios directory exists', () {
      final app = copyAppTree();

      expect(target.isPresent(app), isTrue);
      Directory(app.platformDir('ios')).deleteSync(recursive: true);
      expect(target.isPresent(app), isFalse);
    });

    test('writes the display name and the bundle name into Info.plist', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      final plist = File(app.iosInfoPlist).readAsStringSync();
      expect(
        plist,
        contains('<key>CFBundleDisplayName</key>\n\t\t<string>Komiro</string>'),
      );
      expect(
        plist,
        contains('<key>CFBundleName</key>\n\t\t<string>komiro</string>'),
      );
    });

    test('writes every bundle id and display name into the Xcode project', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      final pbxproj = File(app.iosPbxproj).readAsStringSync();
      expect('dev.madbunnies.komiro'.allMatches(pbxproj), hasLength(27));
      expect(pbxproj, isNot(contains('dev.madbunnies.fablum')));
      expect(
        'INFOPLIST_KEY_CFBundleDisplayName = Komiro;'.allMatches(pbxproj),
        hasLength(9),
      );
    });

    test('writes the localized display name into every .lproj that exists', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      for (final locale in ['de', 'fr', 'ja', 'ar']) {
        final strings = File(
          p.join(
            app.root,
            'ios',
            'Runner',
            '$locale.lproj',
            'InfoPlist.strings',
          ),
        );
        expect(
          strings.readAsStringSync(),
          '"CFBundleDisplayName" = "Komiro";\n',
          reason: locale,
        );
      }
    });

    test(
      'reports a declared locale with no .lproj rather than creating it',
      () {
        final app = copyAppTree();
        renameToKomiro(app);
        editFile(
          app.carinaYaml,
          '    de: Komiro',
          '    de: Komiro\n    es: Komiro',
        );

        final changes = target.apply(app, configOf(app));

        final note = changes.singleWhere((c) => !c.isWrite);
        expect(note.path, p.join(app.root, 'ios', 'Runner', 'es.lproj'));
        expect(note.summary, contains('es'));
        applyChanges(changes);
        expect(
          Directory(p.join(app.root, 'ios', 'Runner', 'es.lproj')).existsSync(),
          isFalse,
        );
      },
    );

    test('a second run produces no writes', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });

    test('the integration rig declares the flavored configurations', () {
      final app = copyFlutterCreateApp();
      declareFacets(app, 'runners, integration');

      applyChanges(target.apply(app, configOf(app)));

      final pbxproj = File(app.iosPbxproj).readAsStringSync();
      for (final flavor in ['prod', 'fixtures']) {
        expect(
          RegExp('name = "Debug-$flavor";').allMatches(pbxproj),
          hasLength(3),
        );
        expect(
          File(app.iosScheme(flavor)).readAsStringSync(),
          contains('buildConfiguration = "Debug-$flavor"'),
        );
      }
      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });

    test('the Podfile maps every flavored configuration', () {
      final app = copyFlutterCreateApp();
      declareFacets(app, 'runners, integration');
      File(app.iosPodfile).writeAsStringSync('''
project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}
''');

      applyChanges(target.apply(app, configOf(app)));

      expect(
        File(app.iosPodfile).readAsStringSync(),
        contains("'Debug-fixtures' => :debug,"),
      );
    });

    test('an app with no integration rig keeps a flavorless project', () {
      final app = copyFlutterCreateApp();

      applyChanges(target.apply(app, configOf(app)));

      expect(
        File(app.iosPbxproj).readAsStringSync(),
        isNot(contains('Debug-fixtures')),
      );
      expect(File(app.iosScheme('fixtures')).existsSync(), isFalse);
    });
  });
}
