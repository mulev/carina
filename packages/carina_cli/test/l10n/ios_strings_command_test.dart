import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/l10n/ios_strings_command.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';
import 'l10n_fixture.dart';

/// An app root with an empty `ios/Runner`, torn down with the test.
TargetApp _app() {
  final app = _rootWithoutRunner();
  Directory(app.iosRunnerDir).createSync(recursive: true);
  return app;
}

/// An app root that has no `ios/` at all.
TargetApp _rootWithoutRunner() {
  final dir = Directory.systemTemp.createTempSync('carina_cli_iosstr_');
  addTearDown(() => dir.deleteSync(recursive: true));
  return TargetApp.at(dir.path);
}

/// The `Localizable.strings` of [locale] inside [app].
File _table(TargetApp app, String locale) =>
    File(p.join(app.iosRunnerDir, '$locale.lproj', 'Localizable.strings'));

void main() {
  group('carina l10n ios-strings', () {
    test('without a source prints the usage line and exits 2', () async {
      final run = await runCarina(['l10n', 'ios-strings', '--root', '.']);

      expect(run.code, 2);
      expect(
        run.out,
        'usage: carina l10n ios-strings [--dry-run] '
        '<translations.json | ->\n',
      );
    });

    test('a missing payload file exits 2', () async {
      final app = _app();

      final run = await runCarina([
        'l10n',
        'ios-strings',
        '--root',
        app.root,
        'nope.json',
      ]);

      expect(run.code, 2);
      expect(run.out, '  ✗ no payload at nope.json\n');
    });

    test('a payload that is not JSON exits 2', () async {
      final app = _app();
      final path = p.join(app.root, 'payload.json');
      File(path).writeAsStringSync('{');

      final run = await runCarina([
        'l10n',
        'ios-strings',
        '--root',
        app.root,
        path,
      ]);

      expect(run.code, 2);
      expect(run.out, '  ✗ $path is not JSON: Unexpected end of input\n');
    });

    test('a payload of the wrong shape exits 2', () async {
      final app = _app();

      final run = await runCarina([
        'l10n',
        'ios-strings',
        '--root',
        app.root,
        writePayload(app, {'fr': 'Chapitres'}),
      ]);

      expect(run.code, 2);
      expect(run.out, '  ✗ fr must map keys to strings\n');
    });

    test('writes the tables and reports per locale', () async {
      final app = _app();

      final run = await runCarina([
        'l10n',
        'ios-strings',
        '--root',
        app.root,
        writePayload(app, {
          'fr': {'Chapters': 'Chapitres'},
          'de': {'Chapters': 'Kapitel'},
        }),
      ]);

      expect(run.code, 0);
      expect(
        run.out,
        '        OK  de.lproj/Localizable.strings: +1 added, ~0 updated\n'
        '        OK  fr.lproj/Localizable.strings: +1 added, ~0 updated\n'
        '\n'
        'Done — 2 added, 0 updated.\n',
      );
      expect(
        _table(app, 'fr').readAsStringSync(),
        '"Chapters" = "Chapitres";\n',
      );
      expect(_table(app, 'de').readAsStringSync(), '"Chapters" = "Kapitel";\n');
    });

    test('a dry run reports and writes nothing', () async {
      final app = _app();

      final run = await runCarina([
        'l10n',
        'ios-strings',
        '--root',
        app.root,
        '--dry-run',
        writePayload(app, {
          'fr': {'Chapters': 'Chapitres'},
        }),
      ]);

      expect(run.code, 0);
      expect(
        run.out,
        '  DRY-RUN  fr.lproj/Localizable.strings: +1 added, ~0 updated\n'
        '\n'
        '[dry run] Done — 1 added, 0 updated.\n',
      );
      expect(_table(app, 'fr').existsSync(), isFalse);
    });

    test('counts an update over an existing table', () async {
      final app = _app();
      _table(app, 'fr')
        ..createSync(recursive: true)
        ..writeAsStringSync('"Chapters" = "Chapitres";\n');

      final run = await runCarina([
        'l10n',
        'ios-strings',
        '--root',
        app.root,
        writePayload(app, {
          'fr': {'Chapters': 'Tomes', 'Books': 'Livres'},
        }),
      ]);

      expect(
        run.out,
        contains('fr.lproj/Localizable.strings: +1 added, ~1 updated'),
      );
      expect(run.out, contains('Done — 1 added, 1 updated.'));
    });

    test('reads the payload from stdin when the source is -', () async {
      final app = _app();

      final run = await runWithStdin(
        (readStdin) => L10nIosStringsCommand(readStdin: readStdin),
        ['--root', app.root, 'ios-strings', '-'],
        jsonEncode({
          'fr': {'Chapters': 'Chapitres'},
        }),
      );

      expect(run.code, 0);
      expect(
        _table(app, 'fr').readAsStringSync(),
        '"Chapters" = "Chapitres";\n',
      );
    });

    test('an app with no ios/Runner exits 2 and writes nothing', () async {
      final app = _rootWithoutRunner();

      final run = await runCarina([
        'l10n',
        'ios-strings',
        '--root',
        app.root,
        writePayload(app, {
          'fr': {'Chapters': 'Chapitres'},
        }),
      ]);

      expect(run.code, 2);
      expect(run.out, '  ✗ no ios/Runner at ${app.iosRunnerDir}\n');
      expect(Directory(app.iosRunnerDir).existsSync(), isFalse);
    });
  });
}
