import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'pbxproj_insert.dart';

/// The Resources build phase UUID every Flutter template ships with.
///
/// The phase is found by this literal rather than by target name, exactly as
/// `add_ios_lproj.py:35` did.
const resourcesPhaseUuid = '97C146EC1CF9000F007C117D';

/// The UUID slot `InfoPlist.strings` file references hash through.
const fileRefSlot = 'file-ref';

/// The UUID slot `Localizable.strings` file references hash through.
const localizableFileRefSlot = 'file-ref-localizable';

/// The UUID slot a variant group hashes through.
const variantGroupSlot = 'variant-group';

/// The UUID slot a build file hashes through.
const buildFileSlot = 'build-file';

/// Each provisioned resource with the file-reference slot it owns.
const resources = <(String, String)>[
  ('InfoPlist.strings', fileRefSlot),
  ('Localizable.strings', localizableFileRefSlot),
];

final _localizations = RegExp(
  r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>',
  dotAll: true,
);
final _plistString = RegExp(r'<string>([^<]+)</string>');

final _knownRegions = RegExp(
  r'(?<header>(?<indent>[ \t]*)knownRegions = \(\n)'
  r'(?<body>.*?)'
  r'(?<close>[ \t]*\);\n)',
  dotAll: true,
);

final _runnerBlocks = RegExp(
  r'\t\t[A-F0-9]+ /\* Runner \*/ = \{\n(?<body>.*?)\n\t\t\};',
  dotAll: true,
);

final _childrenBlock = RegExp(
  r'(?<header>\t\t\tchildren = \(\n)(?<body>.*?)(?<close>\t\t\t\);\n)',
  dotAll: true,
);

final _filesBlock = RegExp(
  r'(?<header>[ \t]*files = \(\n)(?<body>.*?)(?<close>[ \t]*\);\n)',
  dotAll: true,
);

/// The 24-hex id [seed], [slot] and [key] derive.
///
/// [key] is a locale for a file reference and a resource filename for a
/// variant group or a build file — one positional slot, two meanings, which is
/// how the Python wrote it.
String uuidFor(String seed, String slot, String key) => md5
    .convert(utf8.encode('$seed|$slot|$key'))
    .toString()
    .substring(0, 24)
    .toUpperCase();

/// Every locale in [infoPlistText]'s `CFBundleLocalizations`, minus `en`.
List<String> parseLocales(String infoPlistText) {
  final match = _localizations.firstMatch(infoPlistText);
  if (match == null) {
    throw const PbxprojFailure('CFBundleLocalizations not found in Info.plist');
  }
  return [
    for (final entry in _plistString.allMatches(match.group(1)!))
      if (entry.group(1) != 'en') entry.group(1)!,
  ];
}

/// Appends every locale of [locales] that [pbxproj]'s `knownRegions` lacks.
String addKnownRegions(String pbxproj, List<String> locales) {
  final match = _knownRegions.firstMatch(pbxproj);
  if (match == null) {
    throw const PbxprojFailure(
      'knownRegions block not found in project.pbxproj',
    );
  }

  final body = match.namedGroup('body')!;
  final existing = <String>{
    for (final line in body.split('\n'))
      if (line.trim().isNotEmpty) knownRegionValue(line),
  };
  final missing = [
    for (final locale in locales)
      if (!existing.contains(locale)) locale,
  ];
  if (missing.isEmpty) return pbxproj;

  final indent = entryIndent(body, '${match.namedGroup('indent')!}\t');
  final insertion = missing.map((l) => '$indent${pbxToken(l)},\n').join();
  final at = closeStart(match);
  return pbxproj.substring(0, at) + insertion + pbxproj.substring(at);
}

/// Adds a `PBXFileReference` for every `<locale>.lproj/<resource>` [pbxproj]
/// does not already name.
String addFileRefs(
  String pbxproj,
  List<String> locales,
  String seed,
  String resource,
  String fileRefSlot,
) {
  final lines = <String>[];
  for (final locale in locales) {
    final path = '$locale.lproj/$resource';
    if (hasPbxPath(pbxproj, path)) continue;
    final fileUuid = uuidFor(seed, fileRefSlot, locale);
    lines.add(
      '\t\t$fileUuid /* $locale */ = '
      '{isa = PBXFileReference; lastKnownFileType = text.plist.strings; '
      'name = ${pbxToken(locale)}; path = ${pbxToken(path)}; '
      'sourceTree = "<group>"; };\n',
    );
  }
  return insertBeforeSectionEnd(pbxproj, 'PBXFileReference', lines);
}

/// Builds the `PBXVariantGroup` for [resource] when [pbxproj] has none.
String buildVariantGroup(
  String pbxproj,
  List<String> locales,
  String seed,
  String resource,
  String fileRefSlot,
) {
  if (RegExp('name = ${RegExp.escape(resource)};').hasMatch(pbxproj)) {
    return pbxproj;
  }

  final groupUuid = uuidFor(seed, variantGroupSlot, resource);
  final children = locales
      .map((l) => '\t\t\t\t${uuidFor(seed, fileRefSlot, l)} /* $l */,\n')
      .join();
  return insertBeforeSectionEnd(pbxproj, 'PBXVariantGroup', [
    '\t\t$groupUuid /* $resource */ = {\n',
    '\t\t\tisa = PBXVariantGroup;\n',
    '\t\t\tchildren = (\n',
    children,
    '\t\t\t);\n',
    '\t\t\tname = $resource;\n',
    '\t\t\tsourceTree = "<group>";\n',
    '\t\t};\n',
  ]);
}

/// Adds [groupUuid] to the Runner group's children.
String addVariantGroupToRunnerGroup(
  String pbxproj,
  String groupUuid,
  String resource,
) {
  final entry = '$groupUuid /* $resource */,';
  if (pbxproj.contains(entry)) return pbxproj;

  for (final match in _runnerBlocks.allMatches(pbxproj)) {
    final block = match[0]!;
    if (!block.contains('\n\t\t\tpath = Runner;\n')) continue;

    final children = _childrenBlock.firstMatch(block);
    if (children == null) {
      throw const PbxprojFailure('Runner PBXGroup has no children block');
    }

    final indent = entryIndent(children.namedGroup('body')!, '\t\t\t\t');
    final at = closeStart(children);
    final rewritten =
        '${block.substring(0, at)}$indent$entry\n${block.substring(at)}';
    return pbxproj.substring(0, match.start) +
        rewritten +
        pbxproj.substring(match.end);
  }

  throw const PbxprojFailure('Runner PBXGroup not found in project.pbxproj');
}

/// Adds the `PBXBuildFile` for [resource] and its Resources-phase entry.
String addToResourcesPhase(
  String pbxproj,
  String vgUuid,
  String buildUuid,
  String resource,
) {
  var updated = pbxproj;
  if (!updated.contains(
    '/* $resource in Resources */ = {isa = PBXBuildFile;',
  )) {
    updated = insertBeforeSectionEnd(updated, 'PBXBuildFile', [
      '\t\t$buildUuid /* $resource in Resources */ = '
          '{isa = PBXBuildFile; fileRef = $vgUuid /* $resource */; };\n',
    ]);
  }

  final phaseStart = updated.indexOf(
    '\t\t$resourcesPhaseUuid /* Resources */ = {',
  );
  if (phaseStart == -1) {
    throw const PbxprojFailure(
      'Resources phase $resourcesPhaseUuid not found in project.pbxproj',
    );
  }
  var phaseEnd = updated.indexOf('\n\t\t};', phaseStart);
  if (phaseEnd == -1) {
    throw const PbxprojFailure(
      'Resources phase $resourcesPhaseUuid has no closing brace',
    );
  }
  phaseEnd += '\n\t\t};'.length;

  final phase = updated.substring(phaseStart, phaseEnd);
  final entry = '$buildUuid /* $resource in Resources */,';
  if (phase.contains(entry)) return updated;

  final files = _filesBlock.firstMatch(phase);
  if (files == null) {
    throw const PbxprojFailure(
      'Resources phase $resourcesPhaseUuid has no files block',
    );
  }

  final indent = entryIndent(files.namedGroup('body')!, '\t\t\t\t');
  final at = closeStart(files);
  final rewritten =
      '${phase.substring(0, at)}$indent$entry\n${phase.substring(at)}';
  return updated.substring(0, phaseStart) +
      rewritten +
      updated.substring(phaseEnd);
}

/// Returns [pbxproj] with every provisioning step applied, writing nothing.
///
/// This is the whole of `--dry-run`: it touches no file, which is why a dry
/// run costs nothing and cannot half-provision a project.
String mutatePbxproj(String pbxproj, List<String> locales, String seed) {
  var updated = addKnownRegions(pbxproj, locales);
  for (final (resource, slot) in resources) {
    final groupUuid = uuidFor(seed, variantGroupSlot, resource);
    final buildUuid = uuidFor(seed, buildFileSlot, resource);
    updated = addFileRefs(updated, locales, seed, resource, slot);
    updated = buildVariantGroup(updated, locales, seed, resource, slot);
    updated = addVariantGroupToRunnerGroup(updated, groupUuid, resource);
    updated = addToResourcesPhase(updated, groupUuid, buildUuid, resource);
  }
  return updated;
}

/// Creates `<runnerDir>/<locale>.lproj/<resource>` as an empty file when it is
/// missing.
///
/// Content belongs to the app. A strings file that already exists is left
/// byte for byte alone, whatever is in it.
void provisionLprojFiles(String runnerDir, List<String> locales) {
  for (final (resource, _) in resources) {
    for (final locale in locales) {
      final file = File(p.join(runnerDir, '$locale.lproj', resource));
      file.parent.createSync(recursive: true);
      if (!file.existsSync()) file.writeAsStringSync('');
    }
  }
}
