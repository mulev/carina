import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Carina's compiled-in statement of the toolchain it supports.
///
/// Read as text rather than imported: carina does not depend on `carina_cli`,
/// and a lock that forced it to would be a worse trade than a regex.
const _constantFile = 'carina_cli/lib/src/toolchain/supported_toolchain.dart';

/// The value of `static const <name> = '…';` in [source].
String _declared(String source, String name) {
  final match = RegExp("static const $name = '([^']*)'").firstMatch(source);
  expect(
    match,
    isNotNull,
    reason:
        '$_constantFile declares no `static const $name` — SupportedToolchain '
        'is what every consumer reads, so carina cannot state a version '
        'without it',
  );
  return match!.group(1)!;
}

void main() {
  group('SupportedToolchain is locked to carina own toolchain files', () {
    // Without this, every comparison below would pass vacuously on a
    // checkout where the constant was deleted or renamed.
    final file = File(_constantFile);
    test('the constant module exists', () {
      expect(file.existsSync(), isTrue, reason: 'missing $_constantFile');
    });

    final source = file.existsSync() ? file.readAsStringSync() : '';

    test('the Flutter version equals the one .fvmrc pins', () {
      final pinned =
          (jsonDecode(File('.fvmrc').readAsStringSync()) as Map)['flutter'];

      expect(
        _declared(source, 'flutter'),
        pinned,
        reason:
            'SupportedToolchain.flutter and .fvmrc disagree. They are one '
            'decision: every consuming app gets its pin from the constant, '
            'and carina itself is built with what .fvmrc names. Edit both or '
            'neither.',
      );
    });

    test('the Dart constraint equals the root pubspec environment', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final sdk = RegExp(
        r'^environment:\n(?:.*\n)*?  sdk: (\S+)',
        multiLine: true,
      ).firstMatch(pubspec)?.group(1);

      expect(
        _declared(source, 'dartSdk'),
        sdk,
        reason:
            'SupportedToolchain.dartSdk and pubspec.yaml environment.sdk '
            'disagree. carina cannot tell an app to use a Dart constraint it '
            'does not build itself with.',
      );
    });

    test('the Flutter floor equals the one derived from the constant', () {
      final declared = RegExp(
        r'^environment:\n(?:.*\n)*?  flutter: "?([^"\n]+)"?',
        multiLine: true,
      ).firstMatch(File('pubspec.yaml').readAsStringSync())?.group(1);

      // Required here, not optional: master plan requirement 2 gives carina's
      // own pubspecs an `environment.flutter` floor, and the epic's grep
      // criterion allows that literal only because this case locks it to the
      // constant. A consuming app may still omit the key — see the doctor's
      // rule in toolchain_checks.dart — but carina may not.
      expect(
        declared?.trim(),
        '>=${_declared(source, 'flutter')}',
        reason:
            'pubspec.yaml environment.flutter must be the floor '
            'SupportedToolchain.flutterConstraint derives, or carina declares '
            'two Flutter versions and resolves against the wrong one',
      );
    });
  });
}
