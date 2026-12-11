import 'dart:io';

import 'package:carina_cli/src/l10n/arb_layout.dart';
import 'package:carina_cli/src/schema/carina_yaml.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

const _carinaL10nYaml = '''
arb-dir: lib/l10n
template-arb-file: carina_en.arb
output-localization-file: carina_localizations.dart
output-class: CarinaLocalizations
header-file: l10n_header.txt
''';

const _komiroL10nYaml = '''
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
header-file: l10n_header.txt
''';

ArbLayout _parse(String source, {String root = '/app'}) =>
    ArbLayout.parse(source, path: p.join(root, 'l10n.yaml'), root: root);

void main() {
  group('ArbLayout', () {
    test('derives the carina_ prefix from carina_en.arb', () {
      final layout = _parse(_carinaL10nYaml);

      expect(layout.prefix, 'carina_');
      expect(layout.arbDir, endsWith(p.join('lib', 'l10n')));
      expect(p.basename(layout.templatePath), 'carina_en.arb');
    });

    test('derives the app_ prefix from app_en.arb', () {
      expect(_parse(_komiroL10nYaml).prefix, 'app_');
    });

    test('resolves arb-dir against the app root', () {
      final app = copyAppTree();

      final layout = ArbLayout.of(app);

      expect(layout.arbDir, p.join(app.root, 'lib', 'l10n'));
      expect(layout.arbFor('de'), endsWith('app_de.arb'));
    });

    test('lists every locale but the template, in byte order', () {
      final layout = ArbLayout.of(copyAppTree());

      expect(layout.locales(), ['de', 'pt', 'pt_BR']);
    });

    test('lists every ARB file including the template, in byte order', () {
      final layout = ArbLayout.of(copyAppTree());

      expect(layout.arbFiles().map(p.basename).toList(), [
        'app_de.arb',
        'app_en.arb',
        'app_pt.arb',
        'app_pt_BR.arb',
      ]);
    });

    test('returns no locales when the ARB directory is missing', () {
      final app = copyAppTree();
      Directory(p.join(app.root, 'lib', 'l10n')).deleteSync(recursive: true);

      final layout = ArbLayout.of(app);

      expect(layout.arbFiles(), isEmpty);
      expect(layout.locales(), isEmpty);
    });

    test('a missing l10n.yaml is a schema error naming the file', () {
      expect(
        () => ArbLayout.of(copySampleApp()),
        throwsA(
          isA<CarinaSchemaError>().having(
            (e) => e.toString(),
            'toString',
            allOf(contains('l10n.yaml'), contains('does not exist')),
          ),
        ),
      );
    });

    test('a malformed l10n.yaml is a schema error naming the key', () {
      expect(() => _parse('- a\n- b\n'), throwsA(isA<CarinaSchemaError>()));
      expect(
        () => _parse('template-arb-file: app_en.arb\n'),
        throwsA(
          isA<CarinaSchemaError>().having((e) => e.key, 'key', 'arb-dir'),
        ),
      );
      expect(
        () => _parse('arb-dir: lib/l10n\ntemplate-arb-file: strings.json\n'),
        throwsA(
          isA<CarinaSchemaError>().having(
            (e) => e.key,
            'key',
            'template-arb-file',
          ),
        ),
      );
    });
  });

  group('ArbDocument', () {
    test('a round trip preserves key order, metadata and the trailing '
        'newline', () {
      final layout = ArbLayout.of(copyAppTree());
      final source = File(layout.templatePath).readAsStringSync();

      final doc = ArbDocument.read(layout.templatePath);

      expect(doc.entries.keys.toList(), [
        '@@locale',
        'commonRetry',
        '@commonRetry',
        'commonDownloading',
        '@commonDownloading',
      ]);
      expect(
        (doc.entries['@commonDownloading']! as Map)['placeholders'],
        isNotNull,
      );
      expect(doc.trailingNewline, isTrue);
      expect(doc.render(), source);
    });

    test('a round trip keeps a file that has no trailing newline without '
        'one', () {
      final layout = ArbLayout.of(copyAppTree());
      final path = layout.arbFor('pt_BR');
      final source = File(path).readAsStringSync();

      final doc = ArbDocument.read(path);

      expect(doc.trailingNewline, isFalse);
      expect(doc.render(), isNot(endsWith('\n')));
      expect(doc.render(), source);
    });

    test('renders non-ASCII raw', () {
      final layout = ArbLayout.of(copyAppTree());

      final rendered = ArbDocument.read(layout.arbFor('de')).render();

      expect(rendered, contains('herunter…'));
      expect(rendered, isNot(contains(r'\u2026')));
    });
  });
}
