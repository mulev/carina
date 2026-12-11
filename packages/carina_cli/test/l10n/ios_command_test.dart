import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/l10n/lproj_wiring.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';

const _fixturePbxproj =
    'test/fixtures/app_tree/ios/Runner.xcodeproj/project.pbxproj';
const _seed = 'fablum-lproj-2026';

/// The locale directories the fixture tree ships with.
Set<String> _lprojNames(TargetApp app) =>
    app.iosLprojDirs.map((d) => p.basename(d.path)).toSet();

/// The text of the `PBXVariantGroup` named [resource].
String _variantGroup(String pbxproj, String resource) {
  final start = pbxproj.indexOf('/* $resource */ = {\n');
  return pbxproj.substring(start, pbxproj.indexOf('\n\t\t};\n', start));
}

void main() {
  group('carina l10n ios', () {
    test('a dry run on a provisioned app prints unchanged and writes '
        'nothing', () async {
      final app = copyAppTree();

      final run = await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--seed',
        _seed,
        '--dry-run',
      ]);

      expect(run.code, 0);
      expect(run.out, 'project.pbxproj unchanged\n');
      expect(
        File(app.iosPbxproj).readAsStringSync(),
        File(_fixturePbxproj).readAsStringSync(),
      );
    });

    test('a dry run creates no .lproj directory', () async {
      final app = copyAppTree();
      final before = _lprojNames(app);

      await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--seed',
        _seed,
        '--dry-run',
      ]);

      expect(_lprojNames(app), before);
      expect(before, {'ar.lproj', 'de.lproj', 'fr.lproj', 'ja.lproj'});
    });

    test('a dry run reports a project that would change', () async {
      final app = copyAppTree();
      editFile(app.iosPbxproj, '\t\t\t\t"zh-TW",\n', '');

      final run = await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--seed',
        _seed,
        '--dry-run',
      ]);

      expect(run.code, 0);
      expect(run.out, 'project.pbxproj would change\n');
      expect(
        File(app.iosPbxproj).readAsStringSync(),
        isNot(contains('\t\t\t\t"zh-TW",\n')),
      );
    });

    test('a real run prints nothing and leaves the pbxproj '
        'byte-identical', () async {
      final app = copyAppTree();
      final locales = parseLocales(File(app.iosInfoPlist).readAsStringSync());

      final run = await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--seed',
        _seed,
      ]);

      expect(run.code, 0);
      expect(run.out, isEmpty);
      expect(
        File(app.iosPbxproj).readAsStringSync(),
        File(_fixturePbxproj).readAsStringSync(),
      );
      for (final locale in locales) {
        for (final resource in ['InfoPlist.strings', 'Localizable.strings']) {
          expect(
            File(
              p.join(app.iosRunnerDir, '$locale.lproj', resource),
            ).existsSync(),
            isTrue,
            reason: '$locale.lproj/$resource',
          );
        }
      }
    });

    test(
      'a real run never overwrites a strings file that has content',
      () async {
        final app = copyAppTree();
        final strings = File(
          p.join(app.iosRunnerDir, 'de.lproj', 'InfoPlist.strings'),
        );
        strings.parent.createSync(recursive: true);
        strings.writeAsStringSync('"CFBundleName" = "Fablum";\n');

        await runCarina(['l10n', 'ios', '--root', app.root, '--seed', _seed]);

        expect(strings.readAsStringSync(), '"CFBundleName" = "Fablum";\n');
      },
    );

    test('a real run on a project that would not change writes nothing to '
        'the pbxproj', () async {
      final app = copyAppTree();
      final before = File(app.iosPbxproj).lastModifiedSync();

      await runCarina(['l10n', 'ios', '--root', app.root, '--seed', _seed]);

      expect(File(app.iosPbxproj).lastModifiedSync(), before);
    });

    test('without a seed it exits 2', () async {
      final app = copyAppTree();
      File(app.carinaL10nYaml).deleteSync();

      final run = await runCarina(['l10n', 'ios', '--root', app.root]);

      expect(run.code, 2);
      expect(run.out, contains('--seed'));
      expect(run.out, contains('ios.lproj_seed'));
    });

    test('takes the seed from carina_l10n.yaml', () async {
      final app = copyAppTree();

      final run = await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--dry-run',
      ]);

      expect(run.code, 0);
      expect(run.out, 'project.pbxproj unchanged\n');
    });

    test('a carina_l10n.yaml it cannot parse exits 2', () async {
      final app = copyAppTree();
      editFile(app.carinaL10nYaml, 'lproj_seed:', 'lproj-seed:');

      final run = await runCarina(['l10n', 'ios', '--root', app.root]);

      expect(run.code, 2);
      expect(run.out, contains('lproj-seed'));
    });

    test('a missing Info.plist exits 2', () async {
      final app = copyAppTree();
      File(app.iosInfoPlist).deleteSync();

      final run = await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--seed',
        _seed,
      ]);

      expect(run.code, 2);
      expect(run.out, contains(app.iosInfoPlist));
    });

    test('a missing project.pbxproj exits 2', () async {
      final app = copyAppTree();
      File(app.iosPbxproj).deleteSync();

      final run = await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--seed',
        _seed,
      ]);

      expect(run.code, 2);
      expect(run.out, contains(app.iosPbxproj));
    });

    test('a project it cannot find its way around exits 1', () async {
      final app = copyAppTree();
      editFile(app.iosPbxproj, 'knownRegions = (', 'otherRegions = (');

      final run = await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--seed',
        _seed,
      ]);

      expect(run.code, 1);
      expect(run.out, contains('knownRegions block not found'));
    });

    test('a locale added to the app reaches both variant groups', () async {
      final app = copyAppTree();
      editFile(
        app.iosInfoPlist,
        '\t\t\t<string>zh-TW</string>\n',
        '\t\t\t<string>zh-TW</string>\n\t\t\t<string>af</string>\n',
      );

      final run = await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--seed',
        _seed,
      ]);

      expect(run.code, 0);
      final pbxproj = File(app.iosPbxproj).readAsStringSync();
      for (final (resource, slot) in resources) {
        final child = '${uuidFor(_seed, slot, 'af')} /* af */,';
        expect(child.allMatches(pbxproj), hasLength(1), reason: resource);
        expect(
          _variantGroup(pbxproj, resource),
          contains(child),
          reason: resource,
        );
      }
      expect(
        File(
          p.join(app.iosRunnerDir, 'af.lproj', 'InfoPlist.strings'),
        ).readAsStringSync(),
        isEmpty,
      );
    });

    test('a second run after adding a locale changes nothing', () async {
      final app = copyAppTree();
      editFile(
        app.iosInfoPlist,
        '\t\t\t<string>zh-TW</string>\n',
        '\t\t\t<string>zh-TW</string>\n\t\t\t<string>af</string>\n',
      );
      await runCarina(['l10n', 'ios', '--root', app.root, '--seed', _seed]);
      final once = File(app.iosPbxproj).readAsStringSync();

      final run = await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--seed',
        _seed,
      ]);

      expect(run.code, 0);
      expect(File(app.iosPbxproj).readAsStringSync(), once);
    });

    test('a seed the project was not provisioned with exits 2 and writes '
        'nothing', () async {
      final app = copyAppTree();
      final before = File(app.iosPbxproj).readAsStringSync();
      final lprojs = _lprojNames(app);

      final run = await runCarina([
        'l10n',
        'ios',
        '--root',
        app.root,
        '--seed',
        'wrong-seed',
      ]);

      expect(run.code, 2);
      expect(run.out, contains('B57DDEDD2FE24CD1B01CE054'));
      expect(run.out, contains('38254E109CA2D0E8C4B3DCE7'));
      expect(
        run.out,
        contains(uuidFor('wrong-seed', variantGroupSlot, 'InfoPlist.strings')),
      );
      expect(run.out, contains('wrong-seed'));
      expect(File(app.iosPbxproj).readAsStringSync(), before);
      expect(_lprojNames(app), lprojs);
    });

    test('--help lists --seed and --dry-run', () async {
      final run = await runCarina(['l10n', 'ios', '--help']);

      expect(run.out, contains('--seed'));
      expect(run.out, contains('--dry-run'));
    });
  });
}
