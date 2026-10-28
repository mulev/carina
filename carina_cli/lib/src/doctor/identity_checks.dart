import 'dart:io';

import 'package:path/path.dart' as p;

import '../schema/carina_yaml.dart';
import 'doctor_finding.dart';
import 'target_app.dart';

/// Reports every place a native project's identity disagrees with
/// `carina.yaml`.
///
/// A platform absent from `platforms:` is skipped in silence; a platform the
/// app declares whose project directory is missing is an error.
List<DoctorFinding> checkIdentity(CarinaYaml yaml, TargetApp app) => [
  ..._pubspecFindings(yaml, app),
  if (yaml.platforms.contains('android')) ..._androidFindings(yaml, app),
  if (yaml.platforms.contains('ios')) ..._iosFindings(yaml, app),
];

final _pubspecName = RegExp(r'^name:\s*(\S+)\s*$', multiLine: true);
final _pubspecVersion = RegExp(r'^version:\s*(\S+)\s*$', multiLine: true);
final _applicationId = RegExp(r'applicationId\s*=\s*"([^"]*)"');
final _namespace = RegExp(r'namespace\s*=\s*"([^"]*)"');
final _androidLabel = RegExp(r'android:label\s*=\s*"([^"]*)"');
final _bundleId = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER\s*=\s*([^;]+);');
final _displayName = RegExp(
  r'<key>CFBundleDisplayName</key>\s*<string>([^<]*)</string>',
);

List<DoctorFinding> _pubspecFindings(CarinaYaml yaml, TargetApp app) {
  final source = _read(app.pubspec);
  if (source == null) {
    return [
      DoctorFinding.error(
        'The app has no pubspec.yaml',
        detail: 'looked in ${app.root}',
        fix: 'run carina doctor from a Flutter app directory, or pass --root',
      ),
    ];
  }
  return [
    ?_mismatch(
      label: 'pubspec name',
      file: _relative(app, app.pubspec),
      key: 'app.name',
      expected: yaml.app.name,
      found: _pubspecName.firstMatch(source)?.group(1),
    ),
    ?_mismatch(
      label: 'pubspec version',
      file: _relative(app, app.pubspec),
      key: 'app.version',
      expected: yaml.app.version,
      // A declaration without a build number owns the semver only, so the
      // `+41` a release job wrote is not drift. Compare what was declared.
      found: _comparable(
        _pubspecVersion.firstMatch(source)?.group(1),
        yaml.app.version,
      ),
    ),
  ];
}

/// [found] cut down to the shape [expected] declares, so a build number the
/// config does not name is never reported as a mismatch.
String? _comparable(String? found, String expected) {
  if (found == null || expected.contains('+')) return found;
  return found.split('+').first;
}

List<DoctorFinding> _androidFindings(CarinaYaml yaml, TargetApp app) {
  final missing = _missingPlatform(app, 'android');
  if (missing != null) return [missing];

  final gradle = _read(app.androidGradle);
  final manifest = _read(app.androidManifest);
  return [
    ?_mismatch(
      label: 'Android applicationId',
      file: _relative(app, app.androidGradle),
      key: 'app.application_id',
      expected: yaml.app.applicationId,
      found: gradle == null
          ? null
          : _applicationId.firstMatch(gradle)?.group(1),
    ),
    ?_mismatch(
      label: 'Android namespace',
      file: _relative(app, app.androidGradle),
      key: 'app.application_id',
      expected: yaml.app.applicationId,
      found: gradle == null ? null : _namespace.firstMatch(gradle)?.group(1),
    ),
    ?_mismatch(
      label: 'Android android:label',
      file: _relative(app, app.androidManifest),
      key: 'app.display_name',
      expected: yaml.app.displayName,
      found: manifest == null
          ? null
          : _androidLabel.firstMatch(manifest)?.group(1),
    ),
  ];
}

List<DoctorFinding> _iosFindings(CarinaYaml yaml, TargetApp app) {
  final missing = _missingPlatform(app, 'ios');
  if (missing != null) return [missing];

  final plist = _read(app.iosInfoPlist);
  return [
    ..._bundleIdFindings(yaml, app),
    ?_mismatch(
      label: 'iOS CFBundleDisplayName',
      file: _relative(app, app.iosInfoPlist),
      key: 'app.display_name',
      expected: yaml.app.displayName,
      found: plist == null ? null : _displayName.firstMatch(plist)?.group(1),
    ),
  ];
}

/// Compares every `PRODUCT_BUNDLE_IDENTIFIER` in the Xcode project with the
/// declared bundle id.
///
/// An app extension's identifier extends the app's own — fablum ships
/// `…fablum.FablumIntents` and `…fablum.RunnerTests` beside `…fablum` — so an
/// identifier that extends the declared one is the project being correct, not
/// drift. What must hold is that some target carries the bare value.
List<DoctorFinding> _bundleIdFindings(CarinaYaml yaml, TargetApp app) {
  final pbxproj = _read(app.iosPbxproj);
  final file = _relative(app, app.iosPbxproj);
  if (pbxproj == null) {
    return [
      DoctorFinding.error(
        'The iOS project has no $file',
        detail: 'carina.yaml  app.bundle_id: ${yaml.app.bundleId}',
        fix: 'carina sync',
      ),
    ];
  }

  final declared = yaml.app.bundleId;
  final found = _bundleId
      .allMatches(pbxproj)
      .map((match) => match.group(1)!.trim())
      .toSet();
  final foreign = found
      .where((id) => id != declared && !id.startsWith('$declared.'))
      .toList();
  if (found.contains(declared) && foreign.isEmpty) return const [];

  return [
    DoctorFinding.error(
      'iOS PRODUCT_BUNDLE_IDENTIFIER does not match carina.yaml',
      detail:
          'carina.yaml  app.bundle_id: $declared\n'
          '$file  ${(foreign.isEmpty ? found : foreign).join(', ')}',
      fix: 'carina sync',
    ),
  ];
}

DoctorFinding? _missingPlatform(TargetApp app, String platform) =>
    Directory(app.platformDir(platform)).existsSync()
    ? null
    : DoctorFinding.error(
        'carina.yaml declares the $platform platform, which this app has not '
        'created',
        detail: 'missing directory: ${app.platformDir(platform)}',
        fix: 'flutter create --platforms=$platform .',
      );

DoctorFinding? _mismatch({
  required String label,
  required String file,
  required String key,
  required String expected,
  required String? found,
}) => found == expected
    ? null
    : DoctorFinding.error(
        '$label does not match carina.yaml',
        detail:
            'carina.yaml  $key: $expected\n'
            '$file  ${found ?? '(not found)'}',
        fix: 'carina sync',
      );

String? _read(String path) {
  final file = File(path);
  return file.existsSync() ? file.readAsStringSync() : null;
}

String _relative(TargetApp app, String path) =>
    p.relative(path, from: app.root);
