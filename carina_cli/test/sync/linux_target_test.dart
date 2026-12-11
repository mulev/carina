import 'dart:io';

import 'package:carina_cli/src/sync/linux_target.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  group('LinuxTarget', () {
    const target = LinuxTarget();

    test('is present only when the linux directory exists', () {
      final app = copyAppTree();

      expect(target.isPresent(app), isTrue);
      Directory(app.platformDir('linux')).deleteSync(recursive: true);
      expect(target.isPresent(app), isFalse);
    });

    test('writes the binary name and the application id', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      final cmake = File(app.linuxCmake).readAsStringSync();
      expect(cmake, contains('set(BINARY_NAME "komiro")'));
      expect(cmake, contains('set(APPLICATION_ID "dev.madbunnies.komiro")'));
    });

    test('writes both GTK titles, which the hand rename missed', () {
      final app = copyAppTree();
      renameToKomiro(app);
      expect(
        'epist'.allMatches(File(app.linuxApplication).readAsStringSync()),
        hasLength(2),
      );

      applyChanges(target.apply(app, configOf(app)));

      final source = File(app.linuxApplication).readAsStringSync();
      expect(source, isNot(contains('epist')));
      expect(
        source,
        contains('gtk_header_bar_set_title(header_bar, "Komiro")'),
      );
      expect(source, contains('gtk_window_set_title(window, "Komiro")'));
    });

    test('a second run produces no writes', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });
  });
}
