import 'dart:io';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/l10n/arb_layout.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The carina package: `dart test` runs from `packages/carina_cli/`, so
/// `../carina` is `packages/carina`.
final _carina = TargetApp.at('../carina');

void main() {
  group('ArbLayout over carina itself', () {
    test('reads the repo\'s own ARB layout', () {
      final layout = ArbLayout.of(_carina);
      final locales = layout.locales();

      expect(layout.prefix, 'carina_');
      expect(layout.arbDir, endsWith(p.join('lib', 'l10n')));
      expect(locales, isNot(contains('en')));
      expect(locales, containsAll(['de', 'pt', 'pt_BR', 'zh', 'zh_TW']));
      expect(locales.indexOf('pt'), lessThan(locales.indexOf('pt_BR')));
      expect(locales.indexOf('zh'), lessThan(locales.indexOf('zh_TW')));
    });

    test('re-encodes the real English template byte for byte', () {
      final layout = ArbLayout.of(_carina);

      expect(
        ArbDocument.read(layout.templatePath).render(),
        File(layout.templatePath).readAsStringSync(),
      );
    });
  });
}
