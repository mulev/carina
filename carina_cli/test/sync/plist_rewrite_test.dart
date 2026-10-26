import 'dart:io';

import 'package:carina_cli/src/sync/plist_rewrite.dart';
import 'package:test/test.dart';

void main() {
  final plist = File(
    'test/fixtures/app_tree/ios/Runner/Info.plist',
  ).readAsStringSync();
  final macosPlist = File(
    'test/fixtures/app_tree/macos/Runner/Info.plist',
  ).readAsStringSync();

  group('rewritePlistString', () {
    test('moves CFBundleDisplayName and leaves every other line alone', () {
      final rewritten = rewritePlistString(
        plist,
        name: 'CFBundleDisplayName',
        value: 'Komiro',
      );

      expect(rewritten, isNotNull);
      final before = plist.split('\n');
      final after = rewritten!.split('\n');
      expect(after, hasLength(before.length));
      final changed = [
        for (var i = 0; i < before.length; i++)
          if (before[i] != after[i]) i,
      ];
      expect(changed, [9]);
      expect(after[9], '\t\t<string>Komiro</string>');
    });

    test('replaces a build-setting reference when addressed', () {
      expect(
        rewritePlistString(macosPlist, name: 'CFBundleName', value: 'Komiro'),
        contains('<key>CFBundleName</key>\n\t<string>Komiro</string>'),
      );
    });

    test('leaves a reference alone when another key is addressed', () {
      final rewritten = rewritePlistString(
        macosPlist,
        name: 'CFBundleName',
        value: 'Komiro',
      );

      expect(
        rewritten,
        contains(r'<string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>'),
      );
      expect(rewritten, contains(r'<string>$(PRODUCT_COPYRIGHT)</string>'));
    });

    test('an absent key returns null', () {
      expect(
        rewritePlistString(plist, name: 'CFBundleNope', value: 'Komiro'),
        isNull,
      );
    });

    test('a value already in place returns null', () {
      expect(
        rewritePlistString(plist, name: 'CFBundleDisplayName', value: 'Fablum'),
        isNull,
      );
    });
  });
}
