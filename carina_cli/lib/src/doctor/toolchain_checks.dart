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

const _writeFvmrc =
    'write .fvmrc: {"flutter": "${SupportedToolchain.flutter}"}';

List<DoctorFinding> _fvmrcFindings(TargetApp app) {
  final file = File(app.fvmrc);
  if (!file.existsSync()) {
    return [
      DoctorFinding.error(
        'The app pins no Flutter version',
        detail:
            'missing .fvmrc\n'
            'carina supports Flutter ${SupportedToolchain.flutter}',
        fix: _writeFvmrc,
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
      fix: _writeFvmrc,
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
/// `sdk` is required; `flutter` is checked only when the app declares it. The
/// version lives in `.fvmrc`, and an app that omits the floor resolves
/// correctly without it — but an app that carries one must carry the right
/// one, or pub resolves against a version carina does not support.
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
        fix: 'set environment.sdk to ${SupportedToolchain.dartSdk}',
      ),
    if (flutter != null && flutter != SupportedToolchain.flutterConstraint)
      DoctorFinding.error(
        'pubspec.yaml declares a Flutter floor carina does not support',
        detail:
            'carina        environment.flutter: '
            '${SupportedToolchain.flutterConstraint}\n'
            'pubspec.yaml  $flutter',
        fix:
            'set environment.flutter to '
            '${SupportedToolchain.flutterConstraint}, or drop the key and let '
            '.fvmrc carry the version',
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
  // A step that reads the file is correct by construction: whatever .fvmrc
  // holds is already this check's first finding when it is wrong.
  if (inputs?['flutter-version-file'] != null) return null;

  final version = inputs?['flutter-version']?.toString();
  if (version == SupportedToolchain.flutter) return null;

  final where =
      '${p.relative(path, from: app.root)}:${step.span.start.line + 1}';
  return DoctorFinding.error(
    version == null
        ? 'A CI step installs whatever Flutter is newest'
        : 'A CI step installs a Flutter version carina does not support',
    detail:
        'carina  ${SupportedToolchain.flutter}\n'
        '$where  ${version ?? '(no flutter-version)'}',
    fix: 'read the pin: flutter-version-file: .fvmrc',
  );
}
