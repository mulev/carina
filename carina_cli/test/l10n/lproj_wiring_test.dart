import 'dart:io';

import 'package:carina_cli/src/l10n/lproj_wiring.dart';
import 'package:carina_cli/src/l10n/pbxproj_insert.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A Runner project trimmed to the five places the wiring writes into.
///
/// `@` stands in for a tab, the way `test_l10n_scripts.py` wrote it, so the
/// indentation survives a copy-paste. The Resources phase keeps the UUID every
/// Flutter template ships with, because the wiring finds the phase by it.
final _pbxprojFixture =
    r'''
// !$*UTF8*$!
{
/* Begin PBXBuildFile section */
@@97C146FC1CF9000F007C117D /* Main.storyboard in Resources */ = {isa = PBXBuildFile; fileRef = 97C146FA1CF9000F007C117D /* Main.storyboard */; };
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
@@97C146FA1CF9000F007C117D /* Main.storyboard */ = {isa = PBXFileReference; lastKnownFileType = file.storyboard; name = Main.storyboard; path = Base.lproj/Main.storyboard; sourceTree = "<group>"; };
/* End PBXFileReference section */

/* Begin PBXGroup section */
@@97C146F01CF9000F007C117D /* Runner */ = {
@@@isa = PBXGroup;
@@@children = (
@@@@97C146FA1CF9000F007C117D /* Main.storyboard */,
@@@);
@@@path = Runner;
@@@sourceTree = "<group>";
@@};
/* End PBXGroup section */

/* Begin PBXResourcesBuildPhase section */
@@97C146EC1CF9000F007C117D /* Resources */ = {
@@@isa = PBXResourcesBuildPhase;
@@@buildActionMask = 2147483647;
@@@files = (
@@@@97C146FC1CF9000F007C117D /* Main.storyboard in Resources */,
@@@);
@@@runOnlyForDeploymentPostprocessing = 0;
@@};
/* End PBXResourcesBuildPhase section */

/* Begin PBXVariantGroup section */
/* End PBXVariantGroup section */

/* Begin XCConfigurationList section */
@@97C146E91CF9000F007C117D /* Build configuration list */ = {
@@@isa = XCConfigurationList;
@@@knownRegions = (
@@@@en,
@@@@Base,
@@@);
@@};
/* End XCConfigurationList section */
}
'''
        .replaceAll('@', '\t');

/// The `Info.plist` the from-scratch cases read their locales from.
final _infoPlistFixture =
    r'''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
@<key>CFBundleLocalizations</key>
@<array>
@@<string>en</string>
@@<string>de</string>
@@<string>pt_BR</string>
@</array>
</dict>
</plist>
'''
        .replaceAll('@', '\t');

const _fixtureRoot = 'test/fixtures/app_tree';
const _fablumSeed = 'fablum-lproj-2026';
const _scratchLocales = ['de', 'pt_BR'];
const _scratchSeed = 'carina-test';

/// Fablum's real provisioned project, read in place.
String _fablumPbxproj() => File(
  '$_fixtureRoot/ios/Runner.xcodeproj/project.pbxproj',
).readAsStringSync();

/// The locales fablum's real `Info.plist` declares, `en` excluded.
List<String> _fablumLocales() => parseLocales(
  File('$_fixtureRoot/ios/Runner/Info.plist').readAsStringSync(),
);

/// Matches a [PbxprojFailure] carrying exactly [message].
Matcher _failsWith(String message) => throwsA(
  isA<PbxprojFailure>().having((e) => e.toString(), 'toString', message),
);

/// Registers a case asserting that [damage] applied to the pbxproj fixture
/// makes `mutatePbxproj` report [message].
void _refuses(String name, String Function(String) damage, String message) {
  test(name, () {
    expect(
      () => mutatePbxproj(damage(_pbxprojFixture), ['de'], _scratchSeed),
      _failsWith(message),
    );
  });
}

/// A fresh temp directory, removed when the case ends.
String _tempRunner() {
  final dir = Directory.systemTemp.createTempSync('carina_lproj_');
  addTearDown(() => dir.deleteSync(recursive: true));
  return p.join(dir.path, 'Runner');
}

void main() {
  group('parseLocales', () {
    test('parses every locale but en', () {
      expect(parseLocales(_infoPlistFixture), ['de', 'pt_BR']);
    });
  });

  group('uuidFor', () {
    test("derives the UUIDs fablum's project already carries", () {
      // Quoted out of the fixture project: lines 852, 16, 779, 22, 145, 180
      // and 127. A disagreement means the md5 derivation is wrong.
      const expected = {
        (variantGroupSlot, 'InfoPlist.strings'): 'B57DDEDD2FE24CD1B01CE054',
        (buildFileSlot, 'InfoPlist.strings'): '38254E109CA2D0E8C4B3DCE7',
        (variantGroupSlot, 'Localizable.strings'): '5FD67E6707B7D4128022AF06',
        (buildFileSlot, 'Localizable.strings'): '7B74F17475E03A7C473CB76A',
        (fileRefSlot, 'ar'): '7FA7B0244766A64B0D5A6370',
        (fileRefSlot, 'pt-BR'): 'BBA135D3E7A4D56A4671992D',
        (fileRefSlot, 'zh-Hans'): '611C2190CAF92AE5F29CA348',
      };

      for (final entry in expected.entries) {
        final (slot, key) = entry.key;
        expect(uuidFor(_fablumSeed, slot, key), entry.value, reason: key);
      }
    });
  });

  group('mutatePbxproj', () {
    test('wires both resources into a project from scratch', () {
      final result = mutatePbxproj(
        _pbxprojFixture,
        _scratchLocales,
        _scratchSeed,
      );
      void has(String needle) => expect(result, contains(needle));

      has('\t\t\t\tde,\n');
      has('\t\t\t\tpt_BR,\n');
      for (final resource in ['InfoPlist.strings', 'Localizable.strings']) {
        for (final locale in _scratchLocales) {
          has('path = $locale.lproj/$resource;');
        }
        has('name = $resource;');
        has(
          '${uuidFor(_scratchSeed, variantGroupSlot, resource)} '
          '/* $resource */,',
        );
        has('/* $resource in Resources */ = {isa = PBXBuildFile;');
        has(
          '${uuidFor(_scratchSeed, buildFileSlot, resource)} '
          '/* $resource in Resources */,',
        );
      }
    });

    test('provisions InfoPlist.strings before Localizable.strings', () {
      final result = mutatePbxproj(
        _pbxprojFixture,
        _scratchLocales,
        _scratchSeed,
      );
      String groupEntry(String resource) =>
          '${uuidFor(_scratchSeed, variantGroupSlot, resource)} '
          '/* $resource */,';

      expect(
        result.indexOf('name = InfoPlist.strings;'),
        lessThan(result.indexOf('name = Localizable.strings;')),
      );
      expect(
        result.indexOf(groupEntry('InfoPlist.strings')),
        lessThan(result.indexOf(groupEntry('Localizable.strings'))),
      );
    });

    test('a second run changes nothing', () {
      final once = mutatePbxproj(
        _pbxprojFixture,
        _scratchLocales,
        _scratchSeed,
      );

      expect(mutatePbxproj(once, _scratchLocales, _scratchSeed), once);
    });

    test("leaves fablum's provisioned project byte-identical", () {
      final pbx = _fablumPbxproj();
      final locales = _fablumLocales();

      expect(locales, hasLength(51 - 1));
      expect(mutatePbxproj(pbx, locales, _fablumSeed), pbx);
    });

    test('a locale added to an already-provisioned project never reaches the '
        'variant group', () {
      final pbx = _fablumPbxproj();

      final result = mutatePbxproj(pbx, [
        ..._fablumLocales(),
        'xh',
      ], _fablumSeed);

      expect(result, contains('path = xh.lproj/InfoPlist.strings;'));
      expect(
        result,
        isNot(contains('${uuidFor(_fablumSeed, fileRefSlot, 'xh')} /* xh */,')),
      );
    });

    test('a mismatched seed appends dangling group and phase entries', () {
      final pbx = _fablumPbxproj();
      const seed = 'komiro-lproj-2026';
      final groupUuid = uuidFor(seed, variantGroupSlot, 'InfoPlist.strings');

      final result = mutatePbxproj(pbx, _fablumLocales(), seed);

      expect(result, isNot(pbx));
      expect(result, contains('$groupUuid /* InfoPlist.strings */,'));
      expect(result, isNot(contains('$groupUuid /* InfoPlist.strings */ = {')));
    });
  });

  group('provisionLprojFiles', () {
    test('creates an empty strings file per locale and per resource', () {
      final runner = _tempRunner();

      provisionLprojFiles(runner, ['de', 'pt_BR']);

      expect(
        File(
          p.join(runner, 'de.lproj', 'InfoPlist.strings'),
        ).readAsStringSync(),
        '',
      );
      expect(
        File(
          p.join(runner, 'pt_BR.lproj', 'Localizable.strings'),
        ).readAsStringSync(),
        '',
      );
    });

    test('never overwrites a strings file that has content', () {
      final runner = _tempRunner();
      final strings = File(p.join(runner, 'de.lproj', 'InfoPlist.strings'));
      strings.parent.createSync(recursive: true);
      strings.writeAsStringSync('"CFBundleName" = "Carina";\n');

      provisionLprojFiles(runner, ['de']);

      expect(strings.readAsStringSync(), '"CFBundleName" = "Carina";\n');
    });
  });

  group('refuses a project it cannot find its way around', () {
    test('a plist without CFBundleLocalizations', () {
      expect(
        () => parseLocales(
          _infoPlistFixture.replaceAll(
            '<key>CFBundleLocalizations</key>',
            '<key>CFBundleOther</key>',
          ),
        ),
        _failsWith('CFBundleLocalizations not found in Info.plist'),
      );
    });

    _refuses(
      'a project without a knownRegions block',
      (pbx) => pbx.replaceAll('knownRegions = (', 'otherRegions = ('),
      'knownRegions block not found in project.pbxproj',
    );

    _refuses(
      'a project without a PBXFileReference end marker',
      (pbx) => pbx.replaceAll('/* End PBXFileReference section */\n', ''),
      'PBXFileReference section not found in project.pbxproj',
    );

    _refuses(
      'a project without a PBXVariantGroup end marker',
      (pbx) => pbx.replaceAll('/* End PBXVariantGroup section */\n', ''),
      'PBXVariantGroup section not found in project.pbxproj',
    );

    _refuses(
      'a project without a PBXBuildFile end marker',
      (pbx) => pbx.replaceAll('/* End PBXBuildFile section */\n', ''),
      'PBXBuildFile section not found in project.pbxproj',
    );

    _refuses(
      'a Runner group without a children block',
      (pbx) => pbx.replaceAll(
        '\t\t\tchildren = (\n'
            '\t\t\t\t97C146FA1CF9000F007C117D /* Main.storyboard */,\n'
            '\t\t\t);\n',
        '',
      ),
      'Runner PBXGroup has no children block',
    );

    _refuses(
      'a project without a Runner group',
      (pbx) => pbx.replaceAll('\t\t\tpath = Runner;\n', ''),
      'Runner PBXGroup not found in project.pbxproj',
    );

    _refuses(
      'a Resources phase under another UUID',
      (pbx) => pbx.replaceAll(resourcesPhaseUuid, '97C146EC1CF9000F007C117E'),
      'Resources phase $resourcesPhaseUuid not found in project.pbxproj',
    );

    _refuses(
      'a Resources phase without a files block',
      (pbx) => pbx.replaceAll(
        '\t\t\tfiles = (\n'
            '\t\t\t\t97C146FC1CF9000F007C117D /* Main.storyboard in Resources */,\n'
            '\t\t\t);\n',
        '',
      ),
      'Resources phase $resourcesPhaseUuid has no files block',
    );

    test('a Resources phase without a closing brace', () {
      final phaseStart = _pbxprojFixture.indexOf(
        '\t\t$resourcesPhaseUuid /* Resources */ = {',
      );
      final truncated = _pbxprojFixture.substring(
        0,
        _pbxprojFixture.indexOf('\n\t\t};', phaseStart),
      );

      expect(
        () => addToResourcesPhase(
          truncated,
          'VARIANTGROUP',
          'BUILDFILE',
          'InfoPlist.strings',
        ),
        _failsWith('Resources phase $resourcesPhaseUuid has no closing brace'),
      );
    });
  });
}
