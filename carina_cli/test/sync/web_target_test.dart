import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/sync/web_target.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

void main() {
  group('WebTarget', () {
    const target = WebTarget();

    test('is present only when the web directory exists', () {
      final app = copyAppTree();

      expect(target.isPresent(app), isTrue);
      Directory(app.platformDir('web')).deleteSync(recursive: true);
      expect(target.isPresent(app), isFalse);
    });

    test('writes the three index.html spans', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      final index = File(app.webIndex).readAsStringSync();
      expect(index, contains('<title>Komiro</title>'));
      expect(
        index,
        contains('<meta name="apple-mobile-web-app-title" content="Komiro">'),
      );
      expect(
        index,
        contains(
          '<meta name="description" content="Komiro - Epub, PDF &amp; '
          'Audiobook Reader">',
        ),
      );
      expect(index, isNot(contains('A new Flutter project.')));
    });

    test('leaves the base href comment block byte-identical', () {
      final app = copyAppTree();
      renameToKomiro(app);
      final before = File(app.webIndex).readAsStringSync();
      final block = before.substring(
        before.indexOf('  <!--'),
        before.indexOf(r'<base href="$FLUTTER_BASE_HREF">') +
            r'<base href="$FLUTTER_BASE_HREF">'.length,
      );

      applyChanges(target.apply(app, configOf(app)));

      expect(File(app.webIndex).readAsStringSync(), contains(block));
    });

    test('round-trips the manifest indent and final byte', () {
      final app = copyAppTree();
      renameToKomiro(app);
      // fablum's manifest is four-space indented and ends on its closing
      // brace; both are reproduced rather than assumed.
      expect(File(app.webManifest).readAsStringSync(), isNot(endsWith('\n')));

      applyChanges(target.apply(app, configOf(app)));

      final manifest = File(app.webManifest).readAsStringSync();
      expect(manifest, startsWith('{\n    "name": "Komiro",\n'));
      expect(manifest, endsWith('}'));
      expect(manifest, contains('"short_name": "Komiro"'));
      expect(
        manifest,
        contains('"description": "Komiro - Epub, PDF & Audiobook Reader"'),
      );
      final decoded = jsonDecode(manifest) as Map<String, Object?>;
      expect(decoded['icons'], hasLength(4));
      expect(decoded['background_color'], '#0175C2');
      expect(decoded.keys.first, 'name');
    });

    test('keeps a trailing newline when the manifest has one', () {
      final app = copyAppTree();
      renameToKomiro(app);
      final file = File(app.webManifest)
        ..writeAsStringSync('${File(app.webManifest).readAsStringSync()}\n');

      applyChanges(target.apply(app, configOf(app)));

      expect(file.readAsStringSync(), endsWith('}\n'));
    });

    test('a second run produces no writes', () {
      final app = copyAppTree();
      renameToKomiro(app);

      applyChanges(target.apply(app, configOf(app)));

      expect(target.apply(app, configOf(app)).where((c) => c.isWrite), isEmpty);
    });
  });
}
