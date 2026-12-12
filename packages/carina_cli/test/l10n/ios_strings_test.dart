import 'dart:io';

import 'package:carina_cli/src/l10n/ios_strings.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A throwaway `ios/Runner` directory, torn down with the test.
String _runnerDir() {
  final dir = Directory.systemTemp.createTempSync('carina_cli_strings_');
  addTearDown(() => dir.deleteSync(recursive: true));
  return p.join(dir.path, 'ios', 'Runner');
}

/// The `Localizable.strings` of [locale] under [runnerDir].
File _table(String runnerDir, String locale) =>
    File(p.join(runnerDir, '$locale.lproj', 'Localizable.strings'));

void main() {
  group('parseStringsTable', () {
    test('reads a pair per line', () {
      expect(parseStringsTable('"Chapters" = "Chapitres";\n"A" = "B";\n'), {
        'Chapters': 'Chapitres',
        'A': 'B',
      });
    });

    test('tolerates the whitespace Xcode writes', () {
      expect(parseStringsTable('  "Chapters"   =  "Chapitres" ;  \n'), {
        'Chapters': 'Chapitres',
      });
    });

    test('unescapes the control escapes a value can carry', () {
      expect(parseStringsTable(r'"k" = "one\ntwo\ttab\rcr";'), {
        'k': 'one\ntwo\ttab\rcr',
      });
    });

    test('unescapes quotes and backslashes', () {
      expect(parseStringsTable(r'"say \"hi\"" = "a\\b";'), {
        'say "hi"': r'a\b',
      });
    });

    test('ignores every line that is not a pair', () {
      const table =
          '/* MARK: nav */\n\n'
          '"Chapters" = "Chapitres";\n'
          '// trailing note\n';

      expect(parseStringsTable(table), {'Chapters': 'Chapitres'});
    });
  });

  group('renderStringsTable', () {
    test('sorts the keys and ends with a newline', () {
      expect(
        renderStringsTable({'B': 'two', 'A': 'one'}),
        '"A" = "one";\n"B" = "two";\n',
      );
    });

    test('escapes backslashes before quotes', () {
      expect(
        renderStringsTable({r'a\b': 'say "hi"'}),
        r'"a\\b" = "say \"hi\"";'
        '\n',
      );
    });
  });

  group('renderStringsTable escapes', () {
    test('a newline, so the pair stays on one line and survives a reread', () {
      final rendered = renderStringsTable({'k': 'one\ntwo'});

      expect(rendered, '"k" = "one\\ntwo";\n');
      expect(parseStringsTable(rendered), {'k': 'one\ntwo'});
    });

    test('a carriage return and a tab the same way', () {
      final rendered = renderStringsTable({'k': 'a\rb\tc'});

      expect(rendered.split('\n'), hasLength(2));
      expect(parseStringsTable(rendered), {'k': 'a\rb\tc'});
    });
  });

  group('upsertIosStrings', () {
    test('creates a missing table with its .lproj parent', () {
      final runner = _runnerDir();

      final outcomes = upsertIosStrings(runner, {
        'fr': {'Chapters': 'Chapitres'},
      }, dryRun: false);

      expect(outcomes, [
        (name: 'fr.lproj/Localizable.strings', added: 1, updated: 0),
      ]);
      expect(
        _table(runner, 'fr').readAsStringSync(),
        '"Chapters" = "Chapitres";\n',
      );
    });

    test('counts an added, an updated and an unchanged key', () {
      final runner = _runnerDir();
      _table(runner, 'fr')
        ..createSync(recursive: true)
        ..writeAsStringSync('"Chapters" = "Chapitres";\n"Books" = "Livres";\n');

      final outcomes = upsertIosStrings(runner, {
        'fr': {'Chapters': 'Chapitres', 'Books': 'Tomes', 'Notes': 'Notes'},
      }, dryRun: false);

      expect(outcomes.single.added, 1);
      expect(outcomes.single.updated, 1);
      expect(parseStringsTable(_table(runner, 'fr').readAsStringSync()), {
        'Books': 'Tomes',
        'Chapters': 'Chapitres',
        'Notes': 'Notes',
      });
    });

    test('leaves a table nothing moved in byte for byte', () {
      final runner = _runnerDir();
      // Unsorted and commented: a rewrite would normalise both away.
      const original = '/* MARK */\n"Chapters" = "Chapitres";\n"A" = "B";\n';
      _table(runner, 'fr')
        ..createSync(recursive: true)
        ..writeAsStringSync(original);

      final outcomes = upsertIosStrings(runner, {
        'fr': {'Chapters': 'Chapitres'},
      }, dryRun: false);

      expect(outcomes.single, (
        name: 'fr.lproj/Localizable.strings',
        added: 0,
        updated: 0,
      ));
      expect(_table(runner, 'fr').readAsStringSync(), original);
    });

    test('writes a non-ASCII value as UTF-8 and reads it back', () {
      final runner = _runnerDir();

      upsertIosStrings(runner, {
        'zh-Hans': {'Chapters': '章节'},
      }, dryRun: false);

      expect(parseStringsTable(_table(runner, 'zh-Hans').readAsStringSync()), {
        'Chapters': '章节',
      });
    });

    test('a dry run counts what would move and writes nothing', () {
      final runner = _runnerDir();

      final outcomes = upsertIosStrings(runner, {
        'fr': {'Chapters': 'Chapitres'},
      }, dryRun: true);

      expect(outcomes.single.added, 1);
      expect(_table(runner, 'fr').existsSync(), isFalse);
    });

    test('reports the locales in sorted order', () {
      final runner = _runnerDir();

      final outcomes = upsertIosStrings(runner, {
        'fr': {'A': 'un'},
        'de': {'A': 'eins'},
        'zh-Hans': {'A': '一'},
      }, dryRun: true);

      expect(outcomes.map((o) => o.name), [
        'de.lproj/Localizable.strings',
        'fr.lproj/Localizable.strings',
        'zh-Hans.lproj/Localizable.strings',
      ]);
    });
  });
}
