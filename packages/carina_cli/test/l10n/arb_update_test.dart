import 'dart:io';

import 'package:carina_cli/src/l10n/arb_layout.dart';
import 'package:carina_cli/src/l10n/arb_update.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';
import 'l10n_fixture.dart';

void main() {
  group('upsertArb', () {
    test('adds, updates and leaves alone', () {
      final data = <String, dynamic>{
        '@@locale': 'de',
        'commonRetry': 'Erneut versuchen',
      };
      const updates = {'commonError': 'Fehler', 'commonRetry': 'Nochmal'};

      expect(upsertArb(data, updates), (added: 1, updated: 1, unchanged: 0));
      expect(data['commonError'], 'Fehler');
      expect(data['commonRetry'], 'Nochmal');
      expect(data['@@locale'], 'de');
      expect(data.keys.toList(), ['@@locale', 'commonRetry', 'commonError']);

      expect(upsertArb(data, updates), (added: 0, updated: 0, unchanged: 2));
    });

    test('preserves the trailing newline', () {
      final app = withL10nConfig(copySampleApp(), prefix: 'carina_');
      final dir = p.join(app.root, 'lib', 'l10n');
      final de = File(p.join(dir, 'carina_de.arb'))
        ..writeAsStringSync('{\n  "@@locale": "de"\n}\n');
      final fr = File(p.join(dir, 'carina_fr.arb'))
        ..writeAsStringSync('{\n  "@@locale": "fr"\n}');

      ArbUpdate(ArbLayout.of(app)).upsert({
        'de': {'commonError': 'Fehler'},
        'fr': {'commonError': 'Erreur'},
      });

      expect(de.readAsStringSync(), endsWith('}\n'));
      expect(fr.readAsStringSync(), isNot(endsWith('\n')));
    });
  });

  group('deleteArbKeys', () {
    test('removes each key once and ignores the absent', () {
      final data = <String, dynamic>{'@@locale': 'de', 'a': '1', 'b': '2'};

      expect(deleteArbKeys(data, ['a', 'a', 'zz']), 1);
      expect(data.keys.toList(), ['@@locale', 'b']);
    });

    test('a dry delete reports the count and writes nothing', () {
      final app = appWithArbs();
      final layout = ArbLayout.of(app);
      final before = {
        for (final path in layout.arbFiles())
          path: File(path).readAsStringSync(),
      };

      final outcomes = ArbUpdate(layout).delete(['commonRetry'], dryRun: true);

      expect(outcomes.map((o) => o.removed), [1, 1, 1]);
      for (final entry in before.entries) {
        expect(File(entry.key).readAsStringSync(), entry.value);
      }
    });
  });
}
