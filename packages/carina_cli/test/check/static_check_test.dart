import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/check/static_check.dart';
import 'package:carina_cli/src/proc/run_log.dart';
import 'package:carina_cli/src/proc/suite_runner.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/check_project.dart';
import '../helpers/recording_process_starter.dart';
import '../helpers/testing_project.dart' show RecordingStdout;

Future<({int code, String out})> _check(
  String root,
  List<String> packages,
  RecordingProcessStarter host,
) async {
  final printed = StringBuffer();
  final code = await runZoned(
    () => runStaticCheck(
      root: root,
      packages: packages,
      starter: host.call,
      runner: SuiteRunner(
        starter: host.call,
        log: RunLog.create(appRoot: root, kind: 'static'),
        terminal: RecordingStdout(),
      ),
    ),
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) => printed.writeln(line),
    ),
  );
  return (code: code, out: printed.toString());
}

void main() {
  test(
    'a package depending on the Flutter SDK is analyzed by flutter',
    () async {
      final root = checkRoot();
      checkPackage(root, 'app', pubspec: flutterPubspec);
      final host = checkHost();

      final run = await _check(root, ['app'], host);

      expect(run.code, 0, reason: run.out);
      expect(host.argv.last, 'flutter analyze --fatal-infos --fatal-warnings');
    },
  );

  test('a dev_dependency on the SDK is enough to pick flutter', () async {
    final root = checkRoot();
    checkPackage(root, 'plugin', pubspec: flutterTestPubspec);
    final host = checkHost();

    await _check(root, ['plugin'], host);

    expect(host.argv.last, startsWith('flutter analyze'));
  });

  test('a package with no SDK dependency is analyzed by dart', () async {
    final root = checkRoot();
    checkPackage(root, 'tool', pubspec: dartPubspec);
    final host = checkHost();

    await _check(root, ['tool'], host);

    expect(host.argv.last, 'dart analyze --fatal-infos --fatal-warnings');
  });

  test('formatting names the gate\'s files and skips dotted paths', () async {
    final root = checkRoot();
    checkPackage(
      root,
      'app',
      pubspec: flutterPubspec,
      files: ['lib/app.dart', 'test/app_test.dart', '.bricks/app/main.dart'],
    );
    final host = checkHost();

    await _check(root, ['app'], host);

    final format = host.calls[1];
    expect(format.executable, 'dart');
    expect(format.arguments.take(3), [
      'format',
      '--output=none',
      '--set-exit-if-changed',
    ]);
    expect(
      format.arguments.skip(3),
      unorderedEquals(['lib/app.dart', 'test/app_test.dart']),
    );
    expect(format.workingDirectory, p.join(root, 'app'));
  });

  test(
    'a formatting difference exits 1 and never reaches the analyzer',
    () async {
      final root = checkRoot();
      checkPackage(root, 'app', pubspec: flutterPubspec);
      final host = checkHost(formatExit: 1);

      final run = await _check(root, ['app'], host);

      expect(run.code, 1);
      expect(host.argv, hasLength(2));
      expect(host.argv.last, startsWith('dart format'));
    },
  );

  test('an analyzer issue exits 1', () async {
    final root = checkRoot();
    checkPackage(root, 'app', pubspec: flutterPubspec);

    final run = await _check(root, ['app'], checkHost(analyzeExit: 1));

    expect(run.code, 1);
  });

  test(
    'two packages are visited in order, each with its own analyzer',
    () async {
      final root = checkRoot();
      checkPackage(root, 'app', pubspec: flutterPubspec);
      checkPackage(root, 'tool', pubspec: dartPubspec);
      final host = checkHost();

      final run = await _check(root, ['app', 'tool'], host);

      expect(run.code, 0, reason: run.out);
      expect(host.argv, [
        'git ls-files -z --cached --others --exclude-standard -- *.dart',
        startsWith('dart format'),
        'flutter analyze --fatal-infos --fatal-warnings',
        'git ls-files -z --cached --others --exclude-standard -- *.dart',
        startsWith('dart format'),
        'dart analyze --fatal-infos --fatal-warnings',
      ]);
    },
  );

  test(
    'a package directory that is not there exits 2 and spawns nothing',
    () async {
      final root = checkRoot();
      final host = checkHost();

      final run = await _check(root, ['missing'], host);

      expect(run.code, 2);
      expect(run.out, contains('missing'));
      expect(host.calls, isEmpty);
    },
  );

  test('a directory with no pubspec.yaml exits 2', () async {
    final root = checkRoot();
    Directory(p.join(root, 'notapackage')).createSync();
    final host = checkHost();

    final run = await _check(root, ['notapackage'], host);

    expect(run.code, 2);
    expect(run.out, contains('pubspec.yaml'));
    expect(host.calls, isEmpty);
  });

  test('a package with no Dart file the gate can read exits 2', () async {
    final root = checkRoot();
    checkPackage(root, 'empty', pubspec: dartPubspec, files: const []);
    final host = checkHost();

    final run = await _check(root, ['empty'], host);

    expect(run.code, 2);
    expect(run.out, contains('untracked-and-unignored'));
    expect(host.argv, [
      'git ls-files -z --cached --others --exclude-standard -- *.dart',
    ]);
  });

  test('git failing exits 2 with git\'s own stderr', () async {
    final root = checkRoot();
    checkPackage(root, 'app', pubspec: flutterPubspec);

    final run = await _check(root, [
      'app',
    ], checkHost(gitExit: 128, gitStderr: 'fatal: not a git repository'));

    expect(run.code, 2);
    expect(run.out, contains('not a git repository'));
  });

  group('a package with a carina.yaml', () {
    const manifest = 'app:\n  homepage: https://fablum.app/\n';

    /// Writes [manifest] and a `lib/carina.g.dart` carrying the digest of
    /// [generatedFrom], which is what `carina generate` stamps into it.
    String appWithConfig({required String generatedFrom}) {
      final root = checkRoot();
      checkPackage(root, 'app', pubspec: flutterPubspec);
      File(p.join(root, 'app', 'carina.yaml')).writeAsStringSync(manifest);
      final digest = sha256.convert(utf8.encode(generatedFrom));
      File(
        p.join(root, 'app', 'lib', 'carina.g.dart'),
      ).writeAsStringSync('// Digest: sha256:$digest\n');
      return root;
    }

    test('a config generated from another manifest exits 1 unrun', () async {
      final root = appWithConfig(
        generatedFrom: 'app:\n  homepage: https://madbunnies.dev/\n',
      );
      final host = checkHost();

      final run = await _check(root, ['app'], host);

      expect(run.code, 1);
      expect(run.out, contains('The generated config is stale'));
      expect(run.out, contains('fix: carina generate'));
      expect(host.argv, isEmpty);
    });

    test('a current config goes on to format and analyze', () async {
      final root = appWithConfig(generatedFrom: manifest);
      final host = checkHost();

      final run = await _check(root, ['app'], host);

      expect(run.code, 0, reason: run.out);
      expect(host.argv.last, startsWith('flutter analyze'));
    });
  });

  group('analyzerTool', () {
    test('reads the SDK rule, not a list of package names', () {
      final root = checkRoot();
      checkPackage(root, 'plugin', pubspec: flutterTestPubspec);
      checkPackage(root, 'tool', pubspec: dartPubspec);

      expect(analyzerTool(p.join(root, 'plugin', 'pubspec.yaml')), 'flutter');
      expect(analyzerTool(p.join(root, 'tool', 'pubspec.yaml')), 'dart');
    });

    test('a pubspec that is not a map falls back to dart', () {
      final root = checkRoot();
      File(p.join(root, 'pubspec.yaml')).writeAsStringSync('just a string\n');

      expect(analyzerTool(p.join(root, 'pubspec.yaml')), 'dart');
    });
  });
}
