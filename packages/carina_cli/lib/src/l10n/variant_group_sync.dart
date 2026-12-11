import 'lproj_wiring.dart';
import 'pbxproj_insert.dart';

const _blockEnd = '\n\t\t};\n';

/// A located top-level `project.pbxproj` object: its UUID, where it starts in
/// the whole project text, and its own text.
typedef _PbxBlock = ({String uuid, int start, String text});

/// The `PBXVariantGroup` named [resource], or null when there is none.
///
/// Matching is on the object's own `isa`, not on a `name = <resource>;` line
/// anywhere in the file: a plain `PBXFileReference` carrying that name must
/// not be mistaken for the group.
_PbxBlock? _existingVariantGroup(String pbxproj, String resource) {
  final header = RegExp(
    '^\t\t([0-9A-F]{24}) /\\* ${RegExp.escape(resource)} \\*/ = \\{\$',
    multiLine: true,
  );
  for (final match in header.allMatches(pbxproj)) {
    final end = pbxproj.indexOf(_blockEnd, match.end);
    if (end == -1) continue;
    final text = pbxproj.substring(match.start, end + _blockEnd.length);
    if (!text.contains('\n\t\t\tisa = PBXVariantGroup;\n')) continue;
    return (uuid: match.group(1)!, start: match.start, text: text);
  }
  return null;
}

/// The id [locale]'s `<locale>.lproj/<resource>` reference has in [pbxproj],
/// falling back to the one [seed] makes for a reference `addFileRefs` is
/// about to write.
///
/// The two steps have to agree: `addFileRefs` skips a locale whose path the
/// project already names, so keying the child on the computed id instead
/// would point the variant group at an object nothing created.
String _childUuid(
  String pbxproj,
  String locale,
  String seed,
  String resource,
  String fileRefSlot,
) =>
    pbxFileRefUuid(pbxproj, '$locale.lproj/$resource') ??
    uuidFor(seed, fileRefSlot, locale);

/// Creates the `PBXVariantGroup` for [resource] with a child per locale.
String _createVariantGroup(
  String pbxproj,
  List<String> locales,
  String seed,
  String resource,
  String fileRefSlot,
) {
  final groupUuid = uuidFor(seed, variantGroupSlot, resource);
  final children = locales
      .map(
        (l) =>
            '\t\t\t\t${_childUuid(pbxproj, l, seed, resource, fileRefSlot)} '
            '/* $l */,\n',
      )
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

/// Appends the children [locales] needs that [group] does not have.
///
/// Children already present keep their place. Xcode re-sorts a project it
/// saves — fablum's 100 file references are UUID-sorted, not written in locale
/// order — so child order on disk is not this tool's to normalise, it carries
/// no build semantics, and a reorder would move bytes on a project that is
/// correct. A child whose locale left `CFBundleLocalizations` is not removed,
/// matching every other step: this tool has never deleted anything from a
/// project.
String _addMissingChildren(
  String pbxproj,
  _PbxBlock group,
  List<String> locales,
  String seed,
  String resource,
  String fileRefSlot,
) {
  final children = childrenBlock.firstMatch(group.text);
  if (children == null) {
    throw PbxprojFailure('variant group ${group.uuid} has no children block');
  }

  final body = children.namedGroup('body')!;
  final indent = entryIndent(body, '\t\t\t\t');
  final missing = StringBuffer();
  for (final locale in locales) {
    final uuid = _childUuid(pbxproj, locale, seed, resource, fileRefSlot);
    if (body.contains(uuid)) continue;
    missing.write('$indent$uuid /* $locale */,\n');
  }
  if (missing.isEmpty) return pbxproj;

  final at = group.start + closeStart(children);
  return pbxproj.substring(0, at) + missing.toString() + pbxproj.substring(at);
}

/// Brings the variant group for [resource] into the state [locales] describes.
///
/// Creates the group when the project has none. When it exists, appends the
/// children it is missing; nothing already there is moved or removed.
String syncVariantGroup(
  String pbxproj,
  List<String> locales,
  String seed,
  String resource,
  String fileRefSlot,
) {
  final existing = _existingVariantGroup(pbxproj, resource);
  return existing == null
      ? _createVariantGroup(pbxproj, locales, seed, resource, fileRefSlot)
      : _addMissingChildren(
          pbxproj,
          existing,
          locales,
          seed,
          resource,
          fileRefSlot,
        );
}

/// One provisioning object whose UUID the configured seed does not reproduce.
class SeedMismatch {
  /// Creates a mismatch report line.
  SeedMismatch(this.resource, this.object, this.onDisk, this.computed);

  /// The resource the object belongs to, e.g. `InfoPlist.strings`.
  final String resource;

  /// Which object mismatched: `variant group` or `build file`.
  final String object;

  /// The UUID the project carries.
  final String onDisk;

  /// The UUID the configured seed produces.
  final String computed;
}

/// Every provisioning object in [pbxproj] whose UUID [seed] does not
/// reproduce.
///
/// Two of the six provisioning steps compare a computed UUID against the
/// project text, so under a wrong seed they append a reference to an object
/// that does not exist while the content-keyed steps create nothing to own it.
/// The result is a corrupt Runner group and a corrupt Resources phase that a
/// later run with the right seed does not repair.
List<SeedMismatch> findSeedMismatches(String pbxproj, String seed) {
  final found = <SeedMismatch>[];
  for (final (resource, _) in resources) {
    final group = _existingVariantGroup(pbxproj, resource);
    final computedGroup = uuidFor(seed, variantGroupSlot, resource);
    if (group != null && group.uuid != computedGroup) {
      found.add(
        SeedMismatch(resource, 'variant group', group.uuid, computedGroup),
      );
    }

    final build = RegExp(
      '\t\t([0-9A-F]{24}) /\\* ${RegExp.escape(resource)} in Resources \\*/ '
      r'= \{isa = PBXBuildFile;',
    ).firstMatch(pbxproj);
    final computedBuild = uuidFor(seed, buildFileSlot, resource);
    if (build != null && build.group(1) != computedBuild) {
      found.add(
        SeedMismatch(resource, 'build file', build.group(1)!, computedBuild),
      );
    }
  }
  return found;
}

/// Thrown when the project was provisioned with a seed other than the one
/// configured.
///
/// Nothing is written: writing under the wrong seed appends references to
/// objects that do not exist and does not heal on a later run.
class SeedMismatchException implements Exception {
  /// Creates the refusal for [seed] over [mismatches].
  SeedMismatchException(this.seed, this.mismatches);

  /// The seed that was configured or passed.
  final String seed;

  /// Every object whose UUID [seed] does not reproduce.
  final List<SeedMismatch> mismatches;

  @override
  String toString() => [
    'this project was provisioned with a different UUID seed.',
    for (final m in mismatches)
      '    ${m.resource} ${m.object}: on disk ${m.onDisk}, '
          'seed $seed computes ${m.computed}',
    '    Nothing was written. A seed cannot be computed back from a UUID.',
    '    fix: set ios: lproj_seed: in carina_l10n.yaml to the seed this '
        'project was provisioned with, or pass --seed.',
  ].join('\n');
}
