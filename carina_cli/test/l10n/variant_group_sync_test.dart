import 'package:carina_cli/src/l10n/lproj_wiring.dart';
import 'package:carina_cli/src/l10n/variant_group_sync.dart';
import 'package:test/test.dart';

import 'pbxproj_fixture.dart';

const _seed = 'carina-test';
const _resource = 'InfoPlist.strings';

/// The fixture with the variant group for [locales] created.
String _withGroup(List<String> locales) =>
    syncVariantGroup(pbxprojFixture, locales, _seed, _resource, fileRefSlot);

/// The children line [locale] gets inside a variant group.
String _child(String locale) =>
    '\t\t\t\t${uuidFor(_seed, fileRefSlot, locale)} /* $locale */,\n';

void main() {
  group('syncVariantGroup creates', () {
    test('the group when the project has none', () {
      final result = _withGroup(['de', 'fr']);

      expect(result, contains('\t\t\tisa = PBXVariantGroup;\n'));
      expect(result, contains(_child('de')));
      expect(result, contains(_child('fr')));
      expect(result, contains('\t\t\tname = $_resource;\n'));
      expect(result, contains('\t\t\tsourceTree = "<group>";\n'));
      expect(
        result,
        contains(
          '\t\t${uuidFor(_seed, variantGroupSlot, _resource)} '
          '/* $_resource */ = {\n',
        ),
      );
    });

    test('the group even when a file reference carries the same name', () {
      final named = pbxprojFixture.replaceAll(
        'name = Main.storyboard;',
        'name = $_resource;',
      );

      final result = syncVariantGroup(
        named,
        ['de'],
        _seed,
        _resource,
        (fileRefSlot),
      );

      expect(result, contains('\t\t\tisa = PBXVariantGroup;\n'));
      expect(result, contains(_child('de')));
    });
  });

  group('syncVariantGroup reconciles', () {
    test('a locale the existing group is missing', () {
      final provisioned = _withGroup(['de', 'fr']);

      final result = syncVariantGroup(
        provisioned,
        ['de', 'fr', 'af'],
        _seed,
        _resource,
        fileRefSlot,
      );

      expect(result, contains('${_child('fr')}${_child('af')}'));
    });

    test('a locale exactly once', () {
      final provisioned = _withGroup(['de', 'fr']);

      final result = syncVariantGroup(
        provisioned,
        ['de', 'fr', 'af'],
        _seed,
        _resource,
        fileRefSlot,
      );

      expect(_child('af').allMatches(result), hasLength(1));
    });

    test('nothing when the group already has every locale', () {
      final provisioned = _withGroup(['de', 'fr', 'af']);

      expect(
        syncVariantGroup(
          provisioned,
          ['de', 'fr', 'af'],
          _seed,
          _resource,
          fileRefSlot,
        ),
        provisioned,
      );
    });

    test('without reordering the children it found', () {
      final swapped = _withGroup(['de', 'fr']).replaceAll(
        '${_child('de')}${_child('fr')}',
        '${_child('fr')}${_child('de')}',
      );

      expect(
        syncVariantGroup(swapped, ['de', 'fr'], _seed, _resource, fileRefSlot),
        swapped,
      );
    });

    test('a locale whose file reference carries an id the seed never made', () {
      // Xcode's own "Localize…" mints the id for the file reference and puts
      // that id in the variant group. The seed cannot reproduce it, and the
      // file reference exists, so neither step may write anything.
      const xcodeMinted = 'A1B2C3D4E5F60718293A4B5C';
      final localizedInXcode = mutatePbxproj(pbxprojFixture, [
        'de',
        'fr',
      ], _seed).replaceAll(uuidFor(_seed, fileRefSlot, 'de'), xcodeMinted);

      expect(
        syncVariantGroup(
          localizedInXcode,
          ['de', 'fr'],
          _seed,
          _resource,
          fileRefSlot,
        ),
        localizedInXcode,
      );
    });
  });

  group('findSeedMismatches', () {
    final provisioned = mutatePbxproj(pbxprojFixture, ['de', 'fr'], _seed);

    test('reports nothing when the project came from the seed', () {
      expect(findSeedMismatches(provisioned, _seed), isEmpty);
    });

    test('reports the variant group of every resource under a wrong seed', () {
      final found = findSeedMismatches(
        provisioned,
        'other-seed',
      ).where((m) => m.object == 'variant group').toList();

      expect(found.map((m) => m.resource), [
        'InfoPlist.strings',
        'Localizable.strings',
      ]);
      for (final mismatch in found) {
        expect(
          mismatch.onDisk,
          uuidFor(_seed, variantGroupSlot, mismatch.resource),
        );
        expect(
          mismatch.computed,
          uuidFor('other-seed', variantGroupSlot, mismatch.resource),
        );
      }
    });

    test('reports the build file too, so one run names both', () {
      final found = findSeedMismatches(
        provisioned,
        'other-seed',
      ).where((m) => m.object == 'build file').toList();

      expect(found.map((m) => m.resource), [
        'InfoPlist.strings',
        'Localizable.strings',
      ]);
      for (final mismatch in found) {
        expect(
          mismatch.onDisk,
          uuidFor(_seed, buildFileSlot, mismatch.resource),
        );
        expect(
          mismatch.computed,
          uuidFor('other-seed', buildFileSlot, mismatch.resource),
        );
      }
    });

    test('the refusal names both UUIDs, the seed and the fix', () {
      final mismatches = findSeedMismatches(provisioned, 'other-seed');

      final message = SeedMismatchException(
        'other-seed',
        mismatches,
      ).toString();

      expect(message, contains(uuidFor(_seed, variantGroupSlot, _resource)));
      expect(
        message,
        contains(uuidFor('other-seed', variantGroupSlot, _resource)),
      );
      expect(message, contains(uuidFor(_seed, buildFileSlot, _resource)));
      expect(message, contains('other-seed'));
      expect(message, contains('carina_l10n.yaml'));
      expect(message, contains('--seed'));
    });
  });
}
