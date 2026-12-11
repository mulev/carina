import 'package:carina_cli/src/l10n/pbxproj_insert.dart';
import 'package:test/test.dart';

void main() {
  group('pbxToken', () {
    test('quotes a token only when it holds a character outside '
        'A-Za-z0-9_./', () {
      expect(pbxToken('de'), 'de');
      expect(pbxToken('pt_BR'), 'pt_BR');
      expect(pbxToken('pt-BR'), '"pt-BR"');
      expect(pbxToken('zh-Hans'), '"zh-Hans"');
      expect(
        pbxToken('de.lproj/InfoPlist.strings'),
        'de.lproj/InfoPlist.strings',
      );
      expect(
        pbxToken('pt-BR.lproj/InfoPlist.strings'),
        '"pt-BR.lproj/InfoPlist.strings"',
      );
    });
  });

  group('knownRegionValue', () {
    test('reads a knownRegions entry quoted and bare', () {
      expect(knownRegionValue('\t\t\t\ten,'), 'en');
      expect(knownRegionValue('\t\t\t\t"pt-BR",'), 'pt-BR');
    });
  });

  group('entryIndent', () {
    test('takes the entry indent from the first non-blank line', () {
      expect(entryIndent('\t\t\t\ten,\n\t\t\t\tBase,\n', 'X'), '\t\t\t\t');
    });

    test('falls back to the given indent when the body is blank', () {
      expect(entryIndent('', 'X'), 'X');
      expect(entryIndent('\n\n', 'X'), 'X');
    });
  });

  group('hasPbxPath', () {
    test('finds a path quoted and bare', () {
      expect(
        hasPbxPath(
          'path = de.lproj/InfoPlist.strings;',
          'de.lproj/InfoPlist.strings',
        ),
        isTrue,
      );
      expect(
        hasPbxPath(
          'path = "pt-BR.lproj/InfoPlist.strings";',
          'pt-BR.lproj/InfoPlist.strings',
        ),
        isTrue,
      );
      expect(
        hasPbxPath(
          'path = de.lproj/InfoPlist.strings ',
          'de.lproj/InfoPlist.strings',
        ),
        isFalse,
      );
    });
  });

  group('insertBeforeSectionEnd', () {
    test('inserting nothing leaves the project alone even with no '
        'marker', () {
      expect(insertBeforeSectionEnd('x', 'PBXFileReference', []), 'x');
    });

    test('a missing section marker names the section', () {
      expect(
        () => insertBeforeSectionEnd('x', 'PBXFileReference', ['row\n']),
        throwsA(
          isA<PbxprojFailure>().having(
            (e) => e.toString(),
            'toString',
            'PBXFileReference section not found in project.pbxproj',
          ),
        ),
      );
    });

    test('splices the lines in just before the end marker', () {
      expect(
        insertBeforeSectionEnd(
          'head\n/* End PBXFileReference section */\ntail\n',
          'PBXFileReference',
          ['a\n', 'b\n'],
        ),
        'head\na\nb\n/* End PBXFileReference section */\ntail\n',
      );
    });
  });

  group('closeStart', () {
    test('lands on the close group', () {
      const subject = 'files = (\n\t\t\t\tone,\n\t\t\t);\n';
      const closeText = '\t\t\t);\n';
      final pattern = RegExp(
        r'(?<header>[ \t]*files = \(\n)(?<body>.*?)(?<close>[ \t]*\);\n)',
        dotAll: true,
      );

      final match = pattern.firstMatch(subject)!;

      expect(closeStart(match), subject.indexOf(closeText));
    });
  });
}
