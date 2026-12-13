import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../doctor/target_app.dart';
import '../doctor/wiring_checks.dart';
import '../new/flutter_toolchain.dart';
import '../proc/process_host.dart';
import '../proc/suite_runner.dart';
import '../proc/tool_paths.dart';
import 'gate_dart_files.dart';

/// Runs the repo's static gate over [packages], in the order given.
///
/// Each package is formatted over the Dart files under it that git either
/// tracks or does not ignore, then analyzed with the tool its pubspec calls
/// for. Returns `0` when every package is clean, `1` when the generated config
/// is stale or a tool reported a difference or an issue, and `2` when the
/// invocation itself is wrong — a package that is not there, is not a
/// package, or has nothing for the gate to read.
///
/// A package with a `carina.yaml` is an app, and its `lib/carina.g.dart` must
/// be generated from the manifest on disk, or the app compiles the old one.
/// That is checked first, because it is cheap and its fix is one command.
///
/// `format && analyze` and the short-circuit are what the shell rows this
/// replaces already do, so nothing changes on migration day. Strictness is not
/// a toggle: the analyzer always carries `--fatal-infos --fatal-warnings`,
/// because a gate its subject can relax proves nothing.
Future<int> runStaticCheck({
  required String root,
  required List<String> packages,
  required ProcessStarter starter,
  required SuiteRunner runner,
}) async {
  for (final package in packages) {
    final dir = p.join(root, package);
    if (!Directory(dir).existsSync()) {
      print('  ✗ --package $package: no directory at $dir.');
      return 2;
    }
    final app = TargetApp.at(dir);
    final pubspec = app.pubspec;
    if (!File(pubspec).existsSync()) {
      print('  ✗ --package $package: no pubspec.yaml at $pubspec.');
      return 2;
    }

    if (File(app.carinaYaml).existsSync()) {
      final stale = generatedConfigFindings(app);
      if (stale.isNotEmpty) {
        for (final finding in stale) {
          print(finding.render());
        }
        return 1;
      }
    }

    final List<String> files;
    try {
      files = await gateDartFiles(dir, starter: starter);
    } on ToolchainFailure catch (failure) {
      print('  ✗ --package $package: $failure');
      return 2;
    }
    if (files.isEmpty) {
      print(
        '  ✗ --package $package: no .dart file under it is tracked or '
        'untracked-and-unignored, so the gate would pass without checking '
        'anything. Point --package at a package whose sources the gate can '
        'read.',
      );
      return 2;
    }

    print('→ $package: ${files.length} Dart files');
    // Formatting always goes through `dart`: it is an SDK-level operation and
    // only the analyzer branches.
    final formatted = await runner.run(
      label: 'format $package',
      logName: 'format-${p.basename(dir)}',
      executable: toolPath('dart', dir),
      arguments: ['format', '--output=none', '--set-exit-if-changed', ...files],
      workingDirectory: dir,
    );
    if (formatted.isFailure) return 1;

    final tool = analyzerTool(pubspec);
    final analyzed = await runner.run(
      label: '$tool analyze $package',
      logName: 'analyze-${p.basename(dir)}',
      executable: toolPath(tool, dir),
      arguments: ['analyze', '--fatal-infos', '--fatal-warnings'],
      workingDirectory: dir,
    );
    if (analyzed.isFailure) return 1;
  }
  return 0;
}

/// `flutter` when [pubspec] declares any dependency on the Flutter SDK, else
/// `dart`.
///
/// One rule rather than a list of package names: `flutter`, `flutter_test`,
/// `flutter_localizations` and `integration_test` all resolve as
/// `sdk: flutter`, and a package depending on any of them cannot be analyzed
/// by the pure-Dart analyzer.
String analyzerTool(String pubspec) {
  final document = loadYaml(File(pubspec).readAsStringSync());
  if (document is! YamlMap) return 'dart';
  for (final section in const ['dependencies', 'dev_dependencies']) {
    final declared = document[section];
    if (declared is! YamlMap) continue;
    for (final constraint in declared.values) {
      if (constraint is YamlMap && constraint['sdk'] == 'flutter') {
        return 'flutter';
      }
    }
  }
  return 'dart';
}
