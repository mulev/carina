@Timeout(Duration(minutes: 45))
library;

import 'dart:convert';
import 'dart:io';

import 'package:carina_cli/src/toolchain/supported_toolchain.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../helpers/derived_data.dart';
import '../helpers/sample_app.dart';

Directory _workspace(String name) {
  // Generated apps build iOS, which needs CocoaPods — and CocoaPods is resolved
  // by whatever `.ruby-version` covers the app's directory. systemTemp is
  // outside the developer's pinned tree, so the app is created under HOME,
  // which is not.
  final home = Platform.environment['HOME'];
  final parent = home == null ? Directory.systemTemp : Directory(home);
  final directory = parent.createTempSync('carina_new_$name');
  addTearDown(() {
    // Xcode's derived data outlives the workspace it was built for: the suite
    // generates a new app every run, so without this the machine accumulates
    // one `Runner-<hash>` tree per run forever. Measured at 94 GB before this
    // was added, which filled the volume and failed the `cli` row inside a
    // generated app's own build.
    for (final entry in derivedDataFor(directory.path)) {
      entry.deleteSync(recursive: true);
    }
    if (directory.existsSync()) directory.deleteSync(recursive: true);
    expect(
      derivedDataFor(directory.path),
      isEmpty,
      reason: 'DerivedData for ${directory.path} survived the sweep',
    );
  });
  return directory;
}

/// Runs [command] in [directory] and returns its result, failing the test with
/// the tool's own output when it did not succeed.
ProcessResult _run(
  String executable,
  List<String> arguments,
  String directory, {
  bool expectSuccess = true,
  Map<String, String>? environment,
}) {
  final result = Process.runSync(
    executable,
    arguments,
    workingDirectory: directory,
    environment: environment,
  );
  if (expectSuccess && result.exitCode != 0) {
    fail(
      '$executable ${arguments.join(' ')} exited ${result.exitCode}\n'
      '${result.stdout}\n${result.stderr}',
    );
  }
  return result;
}

/// A directory holding a `carina` that runs *this* checkout's CLI.
///
/// The generated app's validators.conf calls `carina`, the command
/// `dart pub global activate carina_cli` installs. Resolving it from the
/// developer's pub cache would test whichever version was activated last;
/// the shim makes the row exercise the tree under test.
String _carinaOnPath() {
  final bin = Directory.systemTemp.createTempSync('carina_bin_');
  addTearDown(() => bin.deleteSync(recursive: true));
  final cli = p.join(Directory.current.path, 'bin', 'carina.dart');
  File(
    p.join(bin.path, 'carina'),
  ).writeAsStringSync('#!/bin/sh\nexec dart run $cli "\$@"\n');
  _run('chmod', ['+x', p.join(bin.path, 'carina')], bin.path);
  return bin.path;
}

/// Commits the generated tree, because `./validate` stamps the commit it ran
/// at and measures staleness from it.
void _commit(String appRoot) {
  _run('git', ['init', '--quiet'], appRoot);
  _run('git', ['config', 'user.email', 'suite@example.com'], appRoot);
  _run('git', ['config', 'user.name', 'carina new suite'], appRoot);
  _run('git', ['add', '-A'], appRoot);
  _run('git', ['commit', '--quiet', '-m', 'scaffold'], appRoot);
}

/// Runs the generated app's own phase-exit stage and returns its ledger.
///
/// A failing row's own log is quoted into the failure: the run's log
/// directory is a temp path on the machine that ran it, so on CI the ledger
/// line is all that would otherwise survive.
String _validate(String appRoot) {
  final run = _run(
    './validate',
    ['run', 'phase-exit'],
    appRoot,
    expectSuccess: false,
    environment: {
      ...Platform.environment,
      'PATH': '${_carinaOnPath()}:${Platform.environment['PATH']}',
    },
  );
  final ledger = File(p.join(appRoot, 'ledger')).readAsStringSync();
  expect(
    run.exitCode,
    0,
    reason:
        '$ledger\n${_failedRowLogs(ledger)}\n'
        '${_failingSuiteLogs(appRoot)}\n${run.stdout}\n${run.stderr}',
  );
  return ledger;
}

/// The last [count] lines of [log], headed by its path.
String _tail(File log, [int count = 120]) {
  final lines = log.readAsLinesSync();
  final from = lines.length > count ? lines.length - count : 0;
  return '--- ${log.path} (last ${lines.length - from} of ${lines.length})\n'
      '${lines.skip(from).join('\n')}';
}

/// Every FAIL row's log, from the directory the ledger header's `log=` names.
String _failedRowLogs(String ledger) {
  final directory = RegExp(r'\blog=(\S+)').firstMatch(ledger)?.group(1);
  if (directory == null) return '(the ledger names no log directory)';
  return [
    for (final row in ledger.split('\n').where((l) => l.contains('\tFAIL\t')))
      File(p.join(directory, '${row.split('\t').first}.log')),
  ].where((log) => log.existsSync()).map(_tail).join('\n');
}

/// The app's own suite logs that recorded a failure. A row's log carries the
/// live view only; Gradle's and xcodebuild's full output is under
/// `test_logs/`, which is where the reason for a failed build is.
String _failingSuiteLogs(String appRoot) {
  final root = Directory(p.join(appRoot, 'test_logs'));
  if (!root.existsSync()) return '(no test_logs directory)';
  return root
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.log'))
      .where((f) => f.readAsStringSync().contains('FAILED'))
      .map((f) => _tail(f, 80))
      .join('\n');
}

/// Runs `carina doctor` over [appRoot] and requires it to find nothing.
///
/// `carina new` owns the state it leaves behind: an app whose own doctor fails
/// the moment it is generated is broken output, not a step the developer still
/// has to take.
Future<void> _doctorIsClean(String appRoot) async {
  final doctor = await runCarina(['doctor', '--root', appRoot]);

  expect(doctor.code, 0, reason: doctor.out);
  expect(doctor.out, contains('no problems found'));
}

/// Runs `carina sync --dry-run` over [appRoot] and requires it to report no
/// leftover.
///
/// The other half of the agreement `_doctorIsClean` proves: `stale,` is the
/// block header `SyncReport.render()` emits only when the scan found
/// something, and asserting on its absence keeps the case independent of how
/// the rest of the report reads.
Future<void> _syncReportsNothingStale(String appRoot) async {
  final sync = await runCarina(['sync', '--root', appRoot, '--dry-run']);

  expect(sync.code, 0, reason: sync.out);
  expect(sync.out, isNot(contains('stale,')), reason: sync.out);
}

/// Requires the app at [appRoot] to carry the toolchain carina supports.
///
/// `carina new` renders the pin from the brick and then syncs the app it just
/// wrote, so a template and a writer that disagreed would show up here as a
/// rewrite of what the brick had rendered a moment earlier.
///
/// The pin is only in force once `.fvm/flutter_sdk` exists: that link is what
/// `~/.fvm-shim` and direnv both resolve, so an app carrying `.fvmrc` alone
/// builds on whatever SDK the shell happened to have. `flutter.version.json`
/// is read through the link rather than from its target path, which keeps the
/// case independent of where this machine's fvm cache lives.
void _carriesThePin(String appRoot) {
  expect(jsonDecode(File(p.join(appRoot, '.fvmrc')).readAsStringSync()), {
    'flutter': SupportedToolchain.flutter,
  });
  final link = Link(p.join(appRoot, '.fvm', 'flutter_sdk'));
  expect(
    link.existsSync(),
    isTrue,
    reason: 'carina new must materialize the pin it writes',
  );
  final sdk = jsonDecode(
    File(
      p.join(link.path, 'bin', 'cache', 'flutter.version.json'),
    ).readAsStringSync(),
  );
  expect((sdk as Map)['frameworkVersion'], SupportedToolchain.flutter);
  // The only place the real bundle is what rendered: `renderBrick` in the
  // unit suite reads `.bricks/` off disk, so a brick edited without
  // `tool/bundle_brick.dart` passes there and fails here.
  expect(
    File(p.join(appRoot, '.envrc')).readAsStringSync(),
    File(p.join(carinaRoot, '.envrc')).readAsStringSync(),
  );
  final environment =
      (loadYaml(File(p.join(appRoot, 'pubspec.yaml')).readAsStringSync())
              as YamlMap)['environment']
          as YamlMap;
  expect(environment['sdk'], SupportedToolchain.dartSdk);
  expect(environment['flutter'], SupportedToolchain.flutterConstraint);
}

void main() {
  test('carina --help lists every subcommand', () async {
    final help = await runCarina(['--help']);

    expect(help.out, contains('new'));
    expect(help.out, contains('doctor'));
    expect(help.out, contains('sync'));
    expect(help.out, contains('generate'));
  });

  test('a default app validates itself', () async {
    final workspace = _workspace('plain');

    final generated = await runCarina([
      '--root',
      workspace.path,
      'new',
      'demo_app',
      '--org',
      'com.example',
      '--carina-path',
      carinaRoot,
    ]);
    expect(generated.code, 0, reason: generated.out);

    final appRoot = p.join(workspace.path, 'demo_app');
    _carriesThePin(appRoot);
    _commit(appRoot);
    final ledger = _validate(appRoot);

    expect(ledger, contains('stage=phase-exit'));
    expect(ledger, contains('static\tPASS'));
    expect(ledger, contains('suites\tPASS'));
    expect(_run('./validate', ['verify', 'phase-exit'], appRoot).exitCode, 0);
    await _doctorIsClean(appRoot);
    await _syncReportsNothingStale(appRoot);
  });

  test('an app with every subsystem on validates itself', () async {
    final workspace = _workspace('full');

    final generated = await runCarina([
      '--root',
      workspace.path,
      'new',
      'demo_full',
      '--org',
      'com.example',
      '--all',
      '--integration-tests',
      '--guidance',
      '--guidance-renderer',
      'spotlight',
      '--platforms',
      'ios,android,macos',
      '--licence',
      'MIT',
      '--repository',
      'https://github.com/example/demo_full',
      '--carina-path',
      carinaRoot,
    ]);
    expect(generated.code, 0, reason: generated.out);

    final appRoot = p.join(workspace.path, 'demo_full');
    _carriesThePin(appRoot);
    _commit(appRoot);
    final ledger = _validate(appRoot);

    expect(ledger, contains('static\tPASS'));
    expect(ledger, contains('suites\tPASS'));
    expect(_run('./validate', ['verify', 'phase-exit'], appRoot).exitCode, 0);
    await _doctorIsClean(appRoot);
    await _syncReportsNothingStale(appRoot);
    // The sweep's positive control. This case declares `--platforms
    // ios,android,macos`, so on a Mac its gate built iOS twice and Xcode must
    // have written at least one entry. Nothing else here would notice a
    // matcher that silently stopped matching: the teardown would delete
    // nothing and then find nothing left, and pass.
    if (Platform.isMacOS) {
      expect(
        derivedDataFor(workspace.path),
        isNotEmpty,
        reason:
            'the generated app built for iOS but no DerivedData entry matched '
            '${workspace.path} — derivedDataFor no longer recognises what '
            'Xcode writes',
      );
    }
  });
}
