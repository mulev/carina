import 'dart:io';

import 'package:carina_cli/src/sync/xcode_project_rewrite.dart';
import 'package:test/test.dart';

void main() {
  final ios = File(
    'test/fixtures/app_tree/ios/Runner.xcodeproj/project.pbxproj',
  ).readAsStringSync();
  final macos = File(
    'test/fixtures/app_tree/macos/Runner.xcodeproj/project.pbxproj',
  ).readAsStringSync();

  int occurrences(String source, String token) =>
      token.allMatches(source).length;

  group('xcodeBundleIdPrefix', () {
    test('reads the shared prefix off the iOS project', () {
      expect(xcodeBundleIdPrefix(ios), 'dev.madbunnies.fablum');
    });

    test('strips a target suffix when every configuration carries one', () {
      expect(xcodeBundleIdPrefix(macos), 'dev.madbunnies.fablum');
    });

    test('a project with no bundle id at all returns null', () {
      expect(xcodeBundleIdPrefix('// nothing here\n'), isNull);
    });
  });

  group('rewriteXcodeProject', () {
    test('moves all 27 bundle ids and keeps every target suffix', () {
      expect(occurrences(ios, 'PRODUCT_BUNDLE_IDENTIFIER'), 27);

      final rewritten = rewriteXcodeProject(
        ios,
        bundleId: 'dev.madbunnies.komiro',
        displayName: 'Komiro',
      );

      expect(rewritten, isNotNull);
      expect(occurrences(rewritten!, 'dev.madbunnies.fablum'), 0);
      expect(occurrences(rewritten, 'dev.madbunnies.komiro'), 27);
      expect(occurrences(rewritten, 'dev.madbunnies.komiro.FablumIntents;'), 9);
      expect(occurrences(rewritten, 'dev.madbunnies.komiro.RunnerTests;'), 9);
      expect(occurrences(rewritten, 'dev.madbunnies.komiro;'), 9);
    });

    test('moves all 9 display names and leaves INFOPLIST_FILE alone', () {
      final rewritten = rewriteXcodeProject(
        ios,
        bundleId: 'dev.madbunnies.komiro',
        displayName: 'Komiro',
      )!;

      expect(
        occurrences(rewritten, 'INFOPLIST_KEY_CFBundleDisplayName = Komiro;'),
        9,
      );
      expect(
        occurrences(rewritten, 'INFOPLIST_FILE = FablumIntents/Info.plist;'),
        occurrences(ios, 'INFOPLIST_FILE = FablumIntents/Info.plist;'),
      );
      expect(rewritten.split('\n'), hasLength(ios.split('\n').length));
    });

    test('a second pass over its own output returns null', () {
      final rewritten = rewriteXcodeProject(
        ios,
        bundleId: 'dev.madbunnies.komiro',
        displayName: 'Komiro',
      )!;

      expect(
        rewriteXcodeProject(
          rewritten,
          bundleId: 'dev.madbunnies.komiro',
          displayName: 'Komiro',
        ),
        isNull,
      );
    });

    test('the macOS project goes through the same code', () {
      final rewritten = rewriteXcodeProject(
        macos,
        bundleId: 'dev.madbunnies.komiro',
        displayName: 'Komiro',
      );

      expect(rewritten, isNotNull);
      expect(
        occurrences(rewritten!, 'dev.madbunnies.komiro.RunnerTests;'),
        occurrences(macos, 'dev.madbunnies.fablum.RunnerTests;'),
      );
      expect(occurrences(rewritten, 'dev.madbunnies.fablum'), 0);
    });

    test('a project with no bundle id is left alone', () {
      expect(
        rewriteXcodeProject(
          '// nothing here\n',
          bundleId: 'dev.madbunnies.komiro',
          displayName: 'Komiro',
        ),
        isNull,
      );
    });
  });
}
