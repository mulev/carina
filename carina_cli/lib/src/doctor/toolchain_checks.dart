import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../toolchain/supported_toolchain.dart';
import 'app_files.dart';
import 'doctor_finding.dart';
import 'target_app.dart';

/// Reports where the app's toolchain disagrees with the one carina supports.
///
/// Three places, read and never written: the `.fvmrc` FVM and CI both resolve,
/// the pubspec's `environment:` block, and every `subosito/flutter-action`
/// step under `.github/workflows/`. Nothing here consults `carina.yaml` — the
/// supported toolchain is carina's statement, not the app's declaration, so
/// there is no key for an app to get wrong.
List<DoctorFinding> checkToolchain(TargetApp app) => [
  ..._fvmrcFindings(app),
  ..._environmentFindings(app),
  for (final path in app.workflowFiles) ..._workflowFindings(app, path),
];

/// Every finding here names the same edit, because one command performs it:
/// `carina sync` writes the pin, the pubspec floor and the CI step from the
/// same constant this check reads.
const _runSync = 'carina sync';

List<DoctorFinding> _fvmrcFindings(TargetApp app) {
  final file = File(app.fvmrc);
  if (!file.existsSync()) {
    return [
      DoctorFinding.error(
        'The app pins no Flutter version',
        detail:
            'missing .fvmrc\n'
            'carina supports Flutter ${SupportedToolchain.flutter}',
        fix: _runSync,
      ),
    ];
  }

  final pinned = _pinnedVersion(file.readAsStringSync());
  if (pinned == SupportedToolchain.flutter) return const [];
  return [
    DoctorFinding.error(
      'The app pins a Flutter version carina does not support',
      detail:
          'carina  ${SupportedToolchain.flutter}\n'
          '.fvmrc  ${pinned ?? '(no flutter key)'}',
      fix: _runSync,
    ),
  ];
}

/// The `flutter` key of an `.fvmrc` body, or null when there is none.
///
/// Tolerant like every other reader the doctor uses: it runs on trees that are
/// mid-migration, and a half-written file should be reported, not thrown on.
String? _pinnedVersion(String source) {
  try {
    final decoded = jsonDecode(source);
    return decoded is Map ? decoded['flutter']?.toString() : null;
  } on FormatException {
    return null;
  }
}

/// What the pubspec's `environment:` block disagrees with.
///
/// Both keys are required, and an app that omits the floor is reported like
/// one that gets it wrong: `carina sync` writes `environment.flutter`
/// whether or not the app already has it, so staying silent here would call
/// a tree clean that the next sync rewrites.
List<DoctorFinding> _environmentFindings(TargetApp app) {
  final pubspec = pubspecOf(app);
  // A missing or malformed pubspec is checkIdentity's finding; reporting it
  // twice adds noise and no information.
  if (pubspec == null) return const [];
  final environment = pubspec['environment'];
  final declared = environment is YamlMap ? environment : null;
  final sdk = declared?['sdk']?.toString();
  final flutter = declared?['flutter']?.toString();

  return [
    if (sdk != SupportedToolchain.dartSdk)
      DoctorFinding.error(
        'pubspec.yaml does not declare the Dart constraint carina supports',
        detail:
            'carina        environment.sdk: ${SupportedToolchain.dartSdk}\n'
            'pubspec.yaml  ${sdk ?? '(not declared)'}',
        fix: _runSync,
      ),
    if (flutter != SupportedToolchain.flutterConstraint)
      DoctorFinding.error(
        flutter == null
            ? 'pubspec.yaml declares no Flutter floor'
            : 'pubspec.yaml declares a Flutter floor carina does not support',
        detail:
            'carina        environment.flutter: '
            '${SupportedToolchain.flutterConstraint}\n'
            'pubspec.yaml  ${flutter ?? '(not declared)'}',
        fix: _runSync,
      ),
  ];
}

/// What the `subosito/flutter-action` steps in the workflow at [path] install.
///
/// Parsed, not grepped: `flutter-version` turns up in comments and in jobs
/// that install nothing, and a substring match reports both.
List<DoctorFinding> _workflowFindings(TargetApp app, String path) {
  final YamlNode document;
  try {
    document = loadYamlNode(File(path).readAsStringSync());
  } on YamlException {
    // A workflow carina cannot parse is the app's own file to repair, and a
    // parser disagreement is not evidence of toolchain drift.
    return const [];
  }
  if (document is! YamlMap) return const [];
  final jobs = document['jobs'];
  if (jobs is! YamlMap) return const [];

  return [
    for (final job in jobs.values.whereType<YamlMap>())
      if (job['steps'] case final YamlList steps)
        for (final step in steps.whereType<YamlMap>())
          if ('${step['uses']}'.startsWith('subosito/flutter-action'))
            ?_stepFinding(app, path, step),
  ];
}

DoctorFinding? _stepFinding(TargetApp app, String path, YamlMap step) {
  final node = step['with'];
  final inputs = node is YamlMap ? node : null;
  final versionFile = inputs?['flutter-version-file']?.toString();
  final version = inputs?['flutter-version']?.toString();
  final channel = inputs?['channel']?.toString();
  // A step that reads `.fvmrc` is correct by construction: whatever the file
  // holds is already this check's first finding when it is wrong. Only when
  // it carries nothing else, though — sync strips `flutter-version` and
  // `channel` off the same step, so a leftover one reads clean here and the
  // next sync still changes the file. Any other version file is a second
  // pin, and one `carina sync` rewrites.
  if (versionFile == '.fvmrc' && version == null && channel == null) {
    return null;
  }
  if (versionFile == null && version == SupportedToolchain.flutter) return null;

  final where =
      '${p.relative(path, from: app.root)}:${step.span.start.line + 1}';
  if (versionFile == '.fvmrc') {
    return DoctorFinding.error(
      'A CI step pins Flutter beside the file it reads',
      detail:
          'carina  flutter-version-file: .fvmrc\n'
          '$where  ${[if (version != null) 'flutter-version: $version', if (channel != null) 'channel: $channel'].join('  ')}',
      fix: _runSync,
    );
  }
  if (versionFile != null) {
    return DoctorFinding.error(
      'A CI step reads the Flutter version from another file',
      detail:
          'carina  .fvmrc\n'
          '$where  $versionFile',
      fix: _runSync,
    );
  }
  return DoctorFinding.error(
    version == null
        ? 'A CI step installs whatever Flutter is newest'
        : 'A CI step installs a Flutter version carina does not support',
    detail:
        'carina  ${SupportedToolchain.flutter}\n'
        '$where  ${version ?? '(no flutter-version)'}',
    fix: _runSync,
  );
}
