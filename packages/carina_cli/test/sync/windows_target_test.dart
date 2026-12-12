import 'dart:io';

import 'package:carina_cli/src/sync/windows_target.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  group('WindowsTarget', () {
    const target = WindowsTarget();

    test('is present only when the windows directory exists', () {
      final app = copyAppTree();

      expect(target.isPresent(app), isTrue);
      Directory(app.platformDir('windows')).deleteSync(recursive: true);
      expect(target.isPresent(app), isFalse);
    });

    test('writes the project name and the binary name', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      final cmake = File(app.windowsCmake).readAsStringSync();
      expect(cmake, contains('project(komiro LANGUAGES CXX)'));
      expect(cmake, contains('set(BINARY_NAME "komiro")'));
    });

    test('writes all six version-block values, com.example included', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      final resource = File(app.windowsResource).readAsStringSync();
      expect(resource, contains('VALUE "CompanyName", "Mad Bunnies"'));
      expect(resource, contains('VALUE "FileDescription", "Komiro"'));
      expect(resource, contains('VALUE "InternalName", "komiro"'));
      expect(
        resource,
        contains(
          'VALUE "LegalCopyright", "Copyright (C) 2026 Mad Bunnies. '
          'All rights reserved."',
        ),
      );
      expect(resource, contains('VALUE "OriginalFilename", "komiro.exe"'));
      expect(resource, contains('VALUE "ProductName", "Komiro"'));
      expect(resource, isNot(contains('com.example')));
      expect(resource, contains('VALUE "FileVersion", VERSION_AS_STRING'));
    });

    test(
      'writes the display name into FileDescription, not the description',
      () {
        final app = copyAppTree();
        renameToKomiro(app);
        final identity = configOf(app).app;

        applyChanges(target.apply(app, configOf(app)));

        expect(identity.displayName, isNot(identity.description));
        expect(
          File(app.windowsResource).readAsStringSync(),
          allOf(
            contains('VALUE "FileDescription", "${identity.displayName}"'),
            isNot(contains(identity.description)),
          ),
        );
      },
    );

    test('writes the window title main.cpp creates', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      expect(
        File(app.windowsMain).readAsStringSync(),
        contains('window.Create(L"Komiro", origin, size)'),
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
