import 'dart:io';

import 'package:path/path.dart' as p;

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'sync_report.dart';

/// Reports artifacts that still carry an identity the app has left behind.
///
/// It runs after the writers, over the post-write tree, so it reports only
/// what sync could not fix — and it reports, never deletes: an `.iml` may be
/// open in an IDE, and an orphan package directory holds real source whose
/// `package` declaration has to move with it.
class StaleIdentityScan {
  /// The scan `carina sync` runs unless `--no-stale-check` turns it off.
  const StaleIdentityScan();

  /// Everything in [app] that disagrees with the identity [config] declares.
  List<StaleArtifact> run(TargetApp app, CarinaYaml config) {
    final identity = config.app;
    final artifacts = <String, StaleArtifact>{};

    void report(
      StaleKind kind,
      String path, {
      required String detail,
      required String fix,
    }) {
      final relative = p.relative(path, from: app.root);
      artifacts.putIfAbsent(
        '${kind.name}:$relative',
        () => StaleArtifact(kind, relative, detail: detail, fix: fix),
      );
    }

    final flavors = _declaredFlavors(app);
    for (final file in _walk(app.root)) {
      final owner = _generatedName.firstMatch(p.basename(file))?.group(1);
      if (owner == null ||
          owner == identity.name ||
          owner == _flutterTarget ||
          flavors.contains(owner)) {
        continue;
      }
      report(
        StaleKind.orphanFile,
        file,
        detail: 'is named for $owner, and this app is ${identity.name}',
        fix: 'delete it; the tool that generated it writes a new one',
      );
    }

    for (final path in _scanned(app)) {
      final token = _leftoverToken(path, identity);
      if (token == null) continue;
      report(
        StaleKind.leftoverToken,
        path,
        detail: 'still names $token',
        fix: 'rewrite it to the current identity, or delete the line',
      );
    }

    final package = identity.applicationId.split('.');
    for (final tree in ['main', 'test']) {
      final kotlin = p.join(app.root, 'android', 'app', 'src', tree, 'kotlin');
      for (final dir in _packageDirs(kotlin)) {
        final parts = p.split(p.relative(dir, from: kotlin));
        if (parts.join('/') == package.join('/')) continue;
        report(
          StaleKind.orphanSourceDir,
          dir,
          detail:
              'holds the ${parts.join('.')} package, and the application id '
              'is ${identity.applicationId}',
          fix:
              'move the sources to ${p.join(tree, 'kotlin', package.join('/'))} '
              'and update their package declaration',
        );
      }
    }

    return artifacts.values.toList();
  }
}

/// The first identifier in [path] that is neither the declared identity nor an
/// extension of it, or a previous name the app still carries.
///
/// A reverse-DNS leftover has a shape the scan recognises unaided. A bare word
/// does not, which is what `app.previous_names` is for: `epist` is just a
/// word, and fablum carried it four phases after the rename.
String? _leftoverToken(String path, CarinaAppIdentity identity) {
  final file = File(path);
  if (!file.existsSync()) return null;
  final source = file.readAsStringSync();
  final organization = identity.applicationId.substring(
    0,
    identity.applicationId.lastIndexOf('.'),
  );
  final declared = {
    identity.applicationId,
    identity.bundleId,
    identity.channelPrefix,
  };
  final pattern = RegExp('${RegExp.escape(organization)}(?:\\.[A-Za-z0-9_]+)+');
  for (final match in pattern.allMatches(source)) {
    final token = match[0]!;
    final extendsDeclared = declared.any(
      (id) => token == id || token.startsWith('$id.'),
    );
    if (!extendsDeclared) return token;
  }
  for (final name in identity.previousNames) {
    if (RegExp('\\b${RegExp.escape(name)}\\b').hasMatch(source)) return name;
  }
  return null;
}

/// The flavors the app's own Xcode projects declare.
///
/// Flutter builds an iOS flavor from build configurations named
/// `Debug-<flavor>`, and the scheme that selects them is `<flavor>.xcscheme`.
/// A scheme whose flavor the project still declares is this app's own, so
/// `prod.xcscheme` beside a `Debug-prod` configuration is the app being
/// correct — not a previous app's leftover.
Set<String> _declaredFlavors(TargetApp app) => {
  for (final path in [app.iosPbxproj, app.macosPbxproj])
    if (File(path).existsSync())
      for (final match in _flavorConfiguration.allMatches(
        File(path).readAsStringSync(),
      ))
        match.group(1)!,
};

/// The files sync owns, plus the workflows that name the project by hand.
///
/// fablum's `.github/workflows/test.yml` still uploads coverage under
/// `flags: epist`, which is the second location worth reading.
List<String> _scanned(TargetApp app) => [
  app.pubspec,
  app.iosInfoPlist,
  app.iosPbxproj,
  app.macosAppInfoXcconfig,
  app.macosPbxproj,
  app.androidManifest,
  app.androidGradle,
  app.windowsCmake,
  app.windowsResource,
  app.windowsMain,
  app.linuxCmake,
  app.linuxApplication,
  app.webIndex,
  app.webManifest,
  ..._workflows(p.join(app.root, '.github', 'workflows')),
];

List<String> _workflows(String dir) {
  final directory = Directory(dir);
  if (!directory.existsSync()) return const [];
  return [
    for (final entity in directory.listSync())
      if (entity is File &&
          const {'.yml', '.yaml'}.contains(p.extension(entity.path)))
        entity.path,
  ];
}

/// Every directory under [root] that holds Kotlin sources directly.
List<String> _packageDirs(String root) {
  final directory = Directory(root);
  if (!directory.existsSync()) return const [];
  final dirs = <String>{};
  for (final entity in directory.listSync(recursive: true)) {
    if (entity is File && p.extension(entity.path) == '.kt') {
      dirs.add(p.dirname(entity.path));
    }
  }
  return dirs.toList();
}

/// Every file under [root], skipping build output and dependency caches —
/// the scan reads basenames, and those directories hold nothing an app named.
Iterable<String> _walk(String root) sync* {
  for (final entity in Directory(root).listSync(followLinks: false)) {
    final name = p.basename(entity.path);
    if (_skipped.contains(name)) continue;
    if (entity is Directory) {
      yield* _walk(entity.path);
    } else if (entity is File) {
      yield entity.path;
    }
  }
}

/// The Flutter template's own target name, which is never an app identifier.
const _flutterTarget = 'Runner';
const _skipped = {
  '.git',
  '.dart_tool',
  '.gradle',
  '.symlinks',
  'build',
  'ephemeral',
  'node_modules',
  'Pods',
};
final _generatedName = RegExp(
  r'^(.+?)(?:_android)?\.(?:iml|storekit|xcscheme)$',
);
final _flavorConfiguration = RegExp(
  r'name = "?(?:Debug|Release|Profile)-([A-Za-z0-9_]+)"?;',
);
