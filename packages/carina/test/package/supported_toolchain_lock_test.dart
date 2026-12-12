import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Carina's compiled-in statement of the toolchain it supports.
///
/// Read as text rather than imported: carina does not depend on `carina_cli`,
/// and a lock that forced it to would be a worse trade than a regex.
const _constantFile =
    '../carina_cli/lib/src/toolchain/supported_toolchain.dart';

/// Every pubspec in this repo that carries the Flutter floor as a literal.
///
/// The app template under `packages/carina_cli/.bricks/` renders both
/// constraints from `SupportedToolchain`, so a generated app cannot drift and
/// is not listed.
const _flutterPubspecs = [
  'pubspec.yaml',
  '../carina_shots/pubspec.yaml',
  '../carina_firebase/pubspec.yaml',
  '../carina_iap/pubspec.yaml',
  'example/pubspec.yaml',
];

/// Those, plus the ones that name the Dart constraint and nothing else.
///
/// `carina_cli` is pure Dart with no Flutter dependency, and the workspace
/// root at the repo root is no package at all, so both declare `sdk` alone.
const _dartPubspecs = [
  ..._flutterPubspecs,
  '../carina_cli/pubspec.yaml',
  '../../pubspec.yaml',
];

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

/// The `environment.<key>` of the pubspec at [path], unquoted.
String? _environment(String path, String key) => RegExp(
  '^environment:\n(?:.*\n)*?  $key: "?([^"\n]+)"?',
  multiLine: true,
).firstMatch(File(path).readAsStringSync())?.group(1)?.trim();

void main() {
  group('SupportedToolchain is locked to carina own toolchain files', () {
    // Without this, every comparison below would pass vacuously on a
    // checkout where the constant was deleted or renamed.
    final file = File(_constantFile);
    test('the constant module exists', () {
      expect(file.existsSync(), isTrue, reason: 'missing $_constantFile');
    });

    final source = file.existsSync() ? file.readAsStringSync() : '';

    test('the Flutter version equals the one every .fvmrc pins', () {
      // `example/` is a consumer like any other app: `carina sync` writes its
      // pin from the constant, so a bump that skips it leaves the repo
      // building two Flutter versions.
      for (final path in const ['../../.fvmrc', 'example/.fvmrc']) {
        final pinned =
            (jsonDecode(File(path).readAsStringSync()) as Map)['flutter'];

        expect(
          _declared(source, 'flutter'),
          pinned,
          reason:
              'SupportedToolchain.flutter and $path disagree. They are one '
              'decision: every consuming app gets its pin from the constant, '
              'and carina itself is built with what .fvmrc names. Edit both '
              'or neither.',
        );
      }
    });

    test('the Dart constraint equals every pubspec environment', () {
      for (final path in _dartPubspecs) {
        expect(
          _environment(path, 'sdk'),
          _declared(source, 'dartSdk'),
          reason:
              'SupportedToolchain.dartSdk and $path environment.sdk '
              'disagree. carina cannot tell an app to use a Dart constraint '
              'it does not build itself with.',
        );
      }
    });

    test('the Flutter floor is derived from the pin, not retyped', () {
      expect(
        _declared(source, 'flutterConstraint'),
        r'>=$flutter',
        reason:
            'flutterConstraint is the form every synced consumer receives. '
            'Written as anything but the floor this interpolates, carina '
            'ships one constraint and checks another.',
      );
    });

    test('every pubspec declares the Flutter floor the constant derives', () {
      // Required here, not optional: master plan requirement 2 gives carina's
      // own pubspecs an `environment.flutter` floor, and the epic's grep
      // criterion allows that literal only because this case locks it to the
      // constant. A consuming app has to carry it too — see the doctor's
      // rule in toolchain_checks.dart.
      for (final path in _flutterPubspecs) {
        expect(
          _environment(path, 'flutter'),
          '>=${_declared(source, 'flutter')}',
          reason:
              '$path environment.flutter must be the floor '
              'SupportedToolchain.flutterConstraint derives, or carina '
              'declares two Flutter versions and resolves against the wrong '
              'one',
        );
      }
    });
  });
}
