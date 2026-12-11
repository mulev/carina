import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final baseline =
      jsonDecode(File('lib/l10n/carina_en.arb').readAsStringSync())
          as Map<String, dynamic>;
  final baselineKeys = baseline.keys
      .where((k) => !k.startsWith('@') && k != '@@locale')
      .toSet();

  final localeFiles =
      Directory('lib/l10n')
          .listSync()
          .whereType<File>()
          .where(
            (f) => f.path.endsWith('.arb') && !f.path.endsWith('carina_en.arb'),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  group('ARB localization coverage', () {
    // Without this, a scan that matched nothing would pass every assertion
    // below in silence.
    test('every non-English locale has a file', () {
      expect(localeFiles, hasLength(50), reason: 'Carina ships 51 locales');
    });

    for (final file in localeFiles) {
      final localeName = file.uri.pathSegments.last
          .replaceAll('carina_', '')
          .replaceAll('.arb', '');

      group(localeName, () {
        late Map<String, dynamic> content;

        setUpAll(() {
          content = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        });

        test('has all keys from carina_en.arb', () {
          final localeKeys = content.keys
              .where((k) => !k.startsWith('@') && k != '@@locale')
              .toSet();
          final missing = baselineKeys.difference(localeKeys).toList()..sort();
          expect(
            missing,
            isEmpty,
            reason: 'Missing keys in $localeName: ${missing.join(', ')}',
          );
        });

        test('has no extra keys absent from carina_en.arb', () {
          final localeKeys = content.keys
              .where((k) => !k.startsWith('@') && k != '@@locale')
              .toSet();
          final extra = localeKeys.difference(baselineKeys).toList()..sort();
          expect(
            extra,
            isEmpty,
            reason: 'Extra keys in $localeName: ${extra.join(', ')}',
          );
        });

        test('all placeholder names from baseline are preserved', () {
          final violations = <String>[];
          for (final key in baselineKeys) {
            final meta = baseline['@$key'] as Map<String, dynamic>?;
            if (meta == null) continue;
            final placeholders =
                (meta['placeholders'] as Map<String, dynamic>?)?.keys ??
                const Iterable<String>.empty();
            final localeValue = content[key]?.toString() ?? '';
            for (final ph in placeholders) {
              // Match {ph} (simple) or {ph, ...} (ICU plural/select).
              final pattern = RegExp(r'\{' + RegExp.escape(ph) + r'[,}]');
              if (!pattern.hasMatch(localeValue)) {
                violations.add('$key: missing {$ph}');
              }
            }
          }
          expect(violations, isEmpty, reason: violations.join('\n'));
        });

        test('no translation value is empty', () {
          final violations = <String>[];
          for (final key in baselineKeys) {
            final value = content[key]?.toString() ?? '';
            if (value.trim().isEmpty) violations.add(key);
          }
          expect(
            violations,
            isEmpty,
            reason: 'Empty values in $localeName: ${violations.join(', ')}',
          );
        });
      });
    }
  });
}
