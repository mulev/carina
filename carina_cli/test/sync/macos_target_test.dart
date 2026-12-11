import 'dart:io';

import 'package:carina_cli/src/sync/macos_target.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  group('MacosTarget', () {
    const target = MacosTarget();

    test('is present only when the macos directory exists', () {
      final app = copyAppTree();

      expect(target.isPresent(app), isTrue);
      Directory(app.platformDir('macos')).deleteSync(recursive: true);
      expect(target.isPresent(app), isFalse);
    });

    test('writes the three AppInfo.xcconfig keys', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      final xcconfig = File(app.macosAppInfoXcconfig).readAsStringSync();
      expect(xcconfig, contains('PRODUCT_NAME = Komiro\n'));
      expect(
        xcconfig,
        contains('PRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.komiro\n'),
      );
      expect(
        xcconfig,
        contains(
          'PRODUCT_COPYRIGHT = Copyright © 2026 Mad Bunnies. '
          'All rights reserved.\n',
        ),
      );
      expect(xcconfig, isNot(contains('com.example')));
    });

    test('writes the RunnerTests bundle id into the Xcode project', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      final pbxproj = File(app.macosPbxproj).readAsStringSync();
      expect(
        'dev.madbunnies.komiro.RunnerTests;'.allMatches(pbxproj),
        hasLength(3),
      );
      expect(pbxproj, isNot(contains('dev.madbunnies.fablum')));
    });

    test('never writes macos/Runner/Info.plist', () {
      final app = copyAppTree();
      renameToKomiro(app);
      final plist = File(p.join(app.root, 'macos', 'Runner', 'Info.plist'));
      final before = plist.readAsStringSync();
      final stamp = plist.lastModifiedSync();

      final changes = target.apply(app, configOf(app));
      applyChanges(changes);

      expect(changes.map((c) => c.path), isNot(contains(plist.path)));
      expect(plist.readAsStringSync(), before);
      expect(plist.lastModifiedSync(), stamp);
    });

    test('a second run produces no writes', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });
  });
}
