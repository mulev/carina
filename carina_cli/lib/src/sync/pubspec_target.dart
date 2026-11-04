import 'dart:io';

import 'package:yaml_edit/yaml_edit.dart';

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'file_edit.dart';
import 'sync_report.dart';
import 'sync_target.dart';
import 'toolchain_target.dart';

/// Writes the app identity into `pubspec.yaml`.
///
/// Not a platform: every Flutter app has a pubspec, so this writer is never
/// gated on `platforms:` and never skipped. The `icons:` and `splash:` blocks
/// are projected whole, because `carina.yaml` owns them — the two donor apps
/// carried byte-identical copies, which is what moving them there removed.
class PubspecTarget implements SyncTarget {
  /// The writer `carina sync` always runs.
  const PubspecTarget();

  @override
  String get id => 'pubspec';

  @override
  bool isPresent(TargetApp app) => File(app.pubspec).existsSync();

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) {
    final identity = config.app;
    final pubspec = FileEdit(app.pubspec)
      ..set('name', (source) => _update(source, ['name'], identity.name))
      ..set(
        'description',
        (source) => _update(source, ['description'], identity.description),
      )
      ..set(
        'version',
        (source) => _update(source, ['version'], _version(source, identity)),
      )
      ..set(
        'flutter_launcher_icons',
        (source) => config.icons.isEmpty
            ? null
            : _update(source, ['flutter_launcher_icons'], config.icons),
      )
      ..set(
        'flutter_native_splash',
        (source) => config.splash.isEmpty
            ? null
            : _update(source, ['flutter_native_splash'], config.splash),
      )
      // The toolchain's `environment:` block rides along here rather than
      // arriving as a second change from `ToolchainTarget`: one file has one
      // writer, which is the rule `android_target.dart:60-63` records.
      ..set('environment', setToolchainEnvironment);
    return [?pubspec.change];
  }
}

/// The version to write: the declared one, carrying the build number the
/// pubspec already holds when `carina.yaml` names none.
///
/// A build number is release machinery — a CI job or a pre-push hook bumps it
/// every time — and a config file that restates it would walk it backwards on
/// the next sync. Declare `1.2.0` and the `+41` on disk survives; declare
/// `1.2.0+41` and sync owns both halves.
String _version(String source, CarinaAppIdentity identity) {
  if (identity.version.contains('+')) return identity.version;
  final build = _pubspecVersion
      .firstMatch(source)
      ?.group(1)
      ?.split('+')
      .elementAtOrNull(1);
  return build == null ? identity.version : '${identity.version}+$build';
}

final _pubspecVersion = RegExp(r'^version:\s*(\S+)\s*$', multiLine: true);

/// Sets one key through `package:yaml_edit`, so every comment, every unrelated
/// key and the file's key order survive the write.
String? _update(String source, List<String> path, Object? value) {
  final editor = YamlEditor(source)..update(path, value);
  final result = editor.toString();
  return result == source ? null : result;
}
