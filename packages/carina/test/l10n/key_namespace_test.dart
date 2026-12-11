// Keeps carina's ARB keys inside the prefixes the framework has reserved, so
// an app's own keys can never mean the same word twice. The list is documented
// for app authors in docs/04-development/localization.md.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every prefix carina is allowed to name a key after: `common` for a string
/// more than one domain facet renders, otherwise the lowerCamel name of the
/// single facet that owns it. An app must not start its own keys with any of
/// them.
const _reservedPrefixes = <String>[
  'common',
  'bootstrap',
  'collection',
  'items',
  'acquisition',
  'catalog',
  'opds',
  'viewer',
  'monetization',
  'guidance',
  'help',
  'debug',
  'layout',
  'images',
  'services',
  'observability',
  'utils',
];

final _keyPattern = RegExp('^(${_reservedPrefixes.join('|')})[A-Z0-9]');

void main() {
  test('every carina key starts with a reserved facet prefix', () {
    final arb =
        jsonDecode(File('lib/l10n/carina_en.arb').readAsStringSync())
            as Map<String, dynamic>;
    final keys = arb.keys.where((k) => !k.startsWith('@')).toList();

    expect(keys, isNotEmpty, reason: 'carina_en.arb holds no keys at all');

    final offenders = keys.where((k) => !_keyPattern.hasMatch(k)).toList()
      ..sort();
    expect(
      offenders,
      isEmpty,
      reason:
          'These keys are outside the reserved prefixes:\n'
          '${offenders.join('\n')}\n'
          'Allowed: ${_reservedPrefixes.join(', ')}.',
    );
  });

  test('a design-system key is rejected', () {
    expect(
      _keyPattern.hasMatch('designSystemButtonLabel'),
      isFalse,
      reason:
          '`designSystem` is deliberately not reserved. A design-system '
          'primitive sits above CarinaLocalizations in the dependency graph '
          'and cannot import it, so it takes its strings from '
          'MaterialLocalizations or from a caller parameter — never from a '
          'carina ARB key.',
    );
  });
}
