import 'dart:io';

import 'package:mason/mason.dart';
import 'package:path/path.dart' as p;

import '../new/carina_app_bundle.dart';
import '../schema/carina_yaml.dart';

/// The rendered files each `scripts:` facet puts carina in charge of, as
/// brick-relative POSIX paths.
///
/// `validators.conf` is the deliberate omission. The runner is placed and never
/// edited; the config beside it is the repo's own — which rows run at which
/// stage is the app's decision, and sync overwriting it would take that
/// decision away. `carina new` still renders it once, into a repo that has
/// none.
///
/// The paths are brick-relative with the mustache section tags stripped:
/// `native`'s two test sources sit under a `{{#platform_ios}}` and a
/// `{{#platform_android}}` directory and its two scripts under a
/// `{{#native_tests}}` one, so an app that declares neither platform renders
/// nothing and the facet owns nothing on disk. One entry also keeps a path
/// variable — the Kotlin test's directory is the application id — and
/// [ownedTestRigPaths] resolves it against the app's config, so what the
/// `native` facet owns on disk is app-specific rather than constant.
const testRigFacets = <String, List<String>>{
  'runners': [
    'validate',
    'scripts/run_all_tests.sh',
    'scripts/selftest_all_tests_runner.sh',
    'scripts/build_number.sh',
  ],
  'native': [
    'ios/RunnerTests/RunnerTests.swift',
    'android/app/src/test/kotlin/{{{application_id_path}}}/MainActivityTest.kt',
    'scripts/run_native_unit_tests.sh',
    'scripts/selftest_native_runner.sh',
  ],
  'integration': [
    'scripts/run_integration_tests.sh',
    'scripts/selftest_integration_runner.sh',
  ],
};

/// The paths [config] declares, in facet order.
///
/// An app with no `scripts:` key owns nothing, which is what makes the whole
/// feature opt-in: sync writes no test-rig file until the app asks for one.
List<String> ownedTestRigPaths(CarinaYaml config) => [
  for (final entry in testRigFacets.entries)
    if (config.scripts.contains(entry.key))
      for (final path in entry.value) _resolvePath(path, config),
];

/// Whether [relative] has to be left runnable after it is written.
bool executableTestRigFile(String relative) =>
    relative == 'validate' || p.posix.extension(relative) == '.sh';

/// The variables the owned templates interpolate, read from [config].
///
/// Narrow on purpose: these templates are shell and a validator config, not the
/// app's Dart sources, so the subsystem and dependency variables `carina new`
/// resolves have no reader here. A tag this map does not answer renders empty —
/// mason applies no `brick.yaml` default at generate time — which is what the
/// coverage guard in `test/sync/test_rig_templates_test.dart` exists to catch.
Map<String, Object?> testRigVariables(CarinaYaml config) => {
  'app_name': config.app.name,
  'display_name': config.app.displayName,
  'application_id': config.app.applicationId,
  'application_id_path': config.app.applicationId.replaceAll('.', '/'),
  'integration_tests': config.scripts.contains('integration'),
  'native_tests': config.scripts.contains('native'),
  for (final platform in CarinaYaml.knownPlatforms)
    'platform_$platform': config.platforms.contains(platform),
};

/// Renders every test-rig file [config] declares, as path → content.
Future<Map<String, String>> renderTestRigFiles(CarinaYaml config) async {
  final owned = ownedTestRigPaths(config).toSet();
  if (owned.isEmpty) return const {};

  final bundle = MasonBundle(
    name: carinaAppBundle.name,
    description: carinaAppBundle.description,
    version: carinaAppBundle.version,
    vars: carinaAppBundle.vars,
    files: [
      for (final file in carinaAppBundle.files)
        if (owned.contains(_resolvePath(_withoutTags(file.path), config))) file,
    ],
  );

  final scratch = Directory.systemTemp.createTempSync('carina_test_rig_');
  try {
    final generator = await MasonGenerator.fromBundle(bundle);
    await generator.generate(
      DirectoryGeneratorTarget(scratch),
      vars: testRigVariables(config),
      fileConflictResolution: FileConflictResolution.overwrite,
    );
    return {
      for (final entity in scratch.listSync(recursive: true))
        if (entity is File)
          p.posix.joinAll(p.split(p.relative(entity.path, from: scratch.path))):
              entity.readAsStringSync(),
    };
  } finally {
    scratch.deleteSync(recursive: true);
  }
}

/// A bundled file's path with its mustache section tags removed.
String _withoutTags(String path) => path.replaceAll(_sectionTag, '');

final _sectionTag = RegExp(r'\{\{[#/^][^}]*\}\}');

/// [path] with its brick path variables resolved against [config].
///
/// Only the Kotlin unit test carries one: its directory is the application id,
/// so the path a facet owns is app-specific and cannot be a constant. Triple
/// braces, because mason HTML-escapes a double-brace path variable and a
/// value holding `/` would render as one literal directory name.
String _resolvePath(String path, CarinaYaml config) => path.replaceAll(
  '{{{application_id_path}}}',
  config.app.applicationId.replaceAll('.', '/'),
);
