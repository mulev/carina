import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Character limits derived from the smallest supported device (320dp
/// portrait). A limit is added by the phase that renders the key in a box too
/// small for a long translation, never invented ahead of the widget.
const Map<String, int> _limits = {'commonGotIt': 10};

void main() {
  final arbFiles =
      Directory('lib/l10n')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.arb'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  group('Translation character limits', () {
    test('every locale has a file', () {
      expect(arbFiles, hasLength(51), reason: 'Carina ships 51 locales');
    });

    for (final file in arbFiles) {
      final fileName = file.uri.pathSegments.last;
      final localeName = fileName
          .replaceAll('carina_', '')
          .replaceAll('.arb', '');

      group(localeName, () {
        late Map<String, dynamic> content;

        setUpAll(() {
          content = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        });

        for (final MapEntry(:key, value: limit) in _limits.entries) {
          test('$key fits within $limit chars', () {
            if (!content.containsKey(key)) return;

            final value = content[key] as String;
            final length = value.runes.length;

            expect(
              length,
              lessThanOrEqualTo(limit),
              reason:
                  '$fileName: "$key" is $length chars (limit $limit): "$value"',
            );
          });
        }
      });
    }
  });
}
