import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/l10n/arb_layout.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';
import 'l10n_fixture.dart';

/// Runs `carina l10n update` against [app] with [flags] and [payload].
Future<({int code, String out})> _update(
  TargetApp app, {
  List<String> flags = const [],
  String? payload,
}) => runCarina(['l10n', 'update', ...flags, '--root', app.root, ?payload]);

/// Every ARB file of [app], path to bytes, for a "nothing moved" assertion.
Map<String, String> _bytesOf(TargetApp app) => {
  for (final path in ArbLayout.of(app).arbFiles())
    path: File(path).readAsStringSync(),
};

/// The contents of [app]'s `app_[locale].arb`.
String _arb(TargetApp app, String locale) =>
    File(p.join(app.root, 'lib', 'l10n', 'app_$locale.arb')).readAsStringSync();

void main() {
  group('carina l10n update', () {
    test('upserts every locale and exits 0', () async {
      final app = appWithArbs();
      final payload = writePayload(app, {
        'de': {'commonError': 'Fehler', 'commonRetry': 'Nochmal'},
        'fr': {'commonRetry': 'Réessayer'},
      });

      final run = await _update(app, payload: payload);

      expect(run.code, 0);
      expect(run.out, contains('        OK  app_de.arb: +1 added, ~1 updated'));
      expect(run.out, contains('        OK  app_fr.arb: =1 unchanged'));
      expect(run.out, contains('Done — 1 added, 1 updated, 1 unchanged.'));
      expect(_arb(app, 'de'), contains('Fehler'));
      expect(_arb(app, 'de'), contains('Nochmal'));
    });

    test('a dry run reports the same counts and writes nothing', () async {
      final app = appWithArbs();
      final payload = writePayload(app, {
        'de': {'commonError': 'Fehler', 'commonRetry': 'Nochmal'},
        'fr': {'commonRetry': 'Réessayer'},
      });
      final before = _bytesOf(app);

      final run = await _update(app, flags: ['--dry-run'], payload: payload);

      expect(run.code, 0);
      expect(run.out, contains('  DRY-RUN  app_de.arb: +1 added, ~1 updated'));
      expect(
        run.out,
        contains('[dry run] Done — 1 added, 1 updated, 1 unchanged.'),
      );
      before.forEach((path, bytes) {
        expect(File(path).readAsStringSync(), bytes);
      });
    });

    test('a locale with no ARB is reported and skipped', () async {
      final app = appWithArbs();
      final payload = writePayload(app, {
        'de': {'commonError': 'Fehler'},
        'zz': {'commonError': 'x'},
      });

      final run = await _update(app, payload: payload);

      expect(run.code, 0);
      expect(run.out, contains('  MISSING  app_zz.arb'));
      expect(
        File(p.join(app.root, 'lib', 'l10n', 'app_zz.arb')).existsSync(),
        isFalse,
      );
      expect(_arb(app, 'de'), contains('Fehler'));
    });

    test('an empty payload prints only the summary', () async {
      final app = appWithArbs();

      final run = await _update(
        app,
        payload: writePayload(app, <String, Object>{}),
      );

      expect(run.code, 0);
      expect(run.out, '\nDone — 0 added, 0 updated, 0 unchanged.\n');
    });

    test('a payload that is already current writes nothing at all', () async {
      final app = appWithArbs();
      final de = File(p.join(app.root, 'lib', 'l10n', 'app_de.arb'))
        ..writeAsStringSync(
          '{\n'
          '    "@@locale": "de",\n'
          '    "commonRetry": "Erneut versuchen"\n'
          '}\n',
        );
      final before = de.readAsStringSync();
      final payload = writePayload(app, {
        'de': {'commonRetry': 'Erneut versuchen'},
        'fr': <String, String>{},
      });

      final run = await _update(app, payload: payload);

      expect(run.code, 0);
      expect(run.out, contains('        OK  app_de.arb: =1 unchanged'));
      expect(run.out, contains('        OK  app_fr.arb: no change'));
      expect(de.readAsStringSync(), before);
    });

    test('--delete strips the key from every locale, template too', () async {
      final app = appWithArbs();
      final payload = writePayload(app, {
        'keys': ['commonRetry'],
      });

      final run = await _update(app, flags: ['--delete'], payload: payload);

      expect(run.code, 0);
      expect(
        run.out,
        stringContainsInOrder([
          '   REMOVED  app_de.arb: -1 removed',
          '   REMOVED  app_en.arb: -1 removed',
          '   REMOVED  app_fr.arb: -1 removed',
        ]),
      );
      expect(run.out, contains('Done — 3 removed.'));
      _bytesOf(app).forEach((path, bytes) {
        expect(bytes, isNot(contains('commonRetry')));
      });
    });

    test('--delete --dry-run reports and writes nothing', () async {
      final app = appWithArbs();
      final payload = writePayload(app, {
        'keys': ['commonRetry'],
      });
      final before = _bytesOf(app);

      final run = await _update(
        app,
        flags: ['--delete', '--dry-run'],
        payload: payload,
      );

      expect(run.code, 0);
      expect(run.out, contains('  DRY-RUN  app_de.arb: -1 removed'));
      expect(run.out, contains('[dry run] Done — 3 removed.'));
      before.forEach((path, bytes) {
        expect(File(path).readAsStringSync(), bytes);
      });
    });

    test('a dash reads the payload from stdin', () async {
      final app = appWithArbs();

      final run = await runUpdateWithStdin([
        '--root',
        app.root,
        'update',
        '-',
      ], '{"de": {"commonError": "Fehler"}}');

      expect(run.code, 0);
      expect(_arb(app, 'de'), contains('Fehler'));
    });

    test('no payload argument exits 2', () async {
      final run = await _update(appWithArbs());

      expect(run.code, 2);
      expect(
        run.out,
        contains(
          'usage: carina l10n update [--dry-run] [--delete] '
          '<translations.json | ->',
        ),
      );
    });

    test('a delete payload without a keys list exits 2', () async {
      final app = appWithArbs();
      final payload = writePayload(app, {
        'de': {'a': 'b'},
      });
      final before = _bytesOf(app);

      final run = await _update(app, flags: ['--delete'], payload: payload);

      expect(run.code, 2);
      expect(
        run.out,
        contains('  ✗ delete mode expects payload: {"keys": ["keyName"]}'),
      );
      before.forEach((path, bytes) {
        expect(File(path).readAsStringSync(), bytes);
      });
    });

    test('a payload path that does not exist exits 2', () async {
      final app = appWithArbs();
      final missing = p.join(app.root, 'absent.json');

      final run = await _update(app, payload: missing);

      expect(run.code, 2);
      expect(run.out, contains('  ✗ no payload at $missing'));
    });

    test('a payload that is not JSON exits 2', () async {
      final app = appWithArbs();
      final path = p.join(app.root, 'payload.json');
      File(path).writeAsStringSync('not json');

      final run = await _update(app, payload: path);

      expect(run.code, 2);
      expect(run.out, contains('is not JSON'));
    });

    test(
      'a payload of the wrong shape exits 2 naming what was wrong',
      () async {
        final app = appWithArbs();

        final list = await _update(app, payload: writePayload(app, ['de']));
        expect(list.code, 2);
        expect(
          list.out,
          contains('  ✗ payload must be {"locale": {"key": "value"}}'),
        );

        final notAMap = await _update(
          app,
          payload: writePayload(app, {'de': 'Fehler'}),
        );
        expect(notAMap.code, 2);
        expect(notAMap.out, contains('  ✗ de must map keys to strings'));

        final notAString = await _update(
          app,
          payload: writePayload(app, {
            'de': {'commonError': 1},
          }),
        );
        expect(notAString.code, 2);
        expect(notAString.out, contains('  ✗ de.commonError must be a string'));
      },
    );

    test('an app with no l10n.yaml exits 2', () async {
      final run = await _update(copySampleApp(), payload: 'payload.json');

      expect(run.code, 2);
      expect(run.out, contains('l10n.yaml'));
    });

    test('--help lists both flags', () async {
      final run = await runCarina(['l10n', 'update', '--help']);

      expect(run.out, contains('--dry-run'));
      expect(run.out, contains('--delete'));
    });
  });
}
