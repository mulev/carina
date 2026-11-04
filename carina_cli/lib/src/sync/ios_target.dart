import 'dart:io';

import 'package:path/path.dart' as p;

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'file_edit.dart';
import 'fixture_flavors.dart';
import 'plist_rewrite.dart';
import 'podfile_configurations.dart';
import 'sync_report.dart';
import 'sync_target.dart';
import 'xcode_flavor_configurations.dart';
import 'xcode_flavor_scheme.dart';
import 'xcode_project_rewrite.dart';

/// Writes the app identity into the iOS runner, and the build configurations
/// and schemes a declared integration rig's flavor needs.
class IosTarget implements SyncTarget {
  /// The writer `carina sync` registers for `ios`.
  const IosTarget();

  @override
  String get id => 'ios';

  @override
  bool isPresent(TargetApp app) =>
      Directory(app.platformDir('ios')).existsSync();

  @override
  List<SyncChange> apply(TargetApp app, CarinaYaml config) {
    final identity = config.app;
    final plist = FileEdit(app.iosInfoPlist)
      ..set(
        'CFBundleDisplayName',
        (source) => rewritePlistString(
          source,
          name: 'CFBundleDisplayName',
          value: identity.displayName,
        ),
      )
      ..set(
        'CFBundleName',
        (source) => rewritePlistString(
          source,
          name: 'CFBundleName',
          value: identity.name,
        ),
      );
    final project = FileEdit(app.iosPbxproj)
      ..set(
        'PRODUCT_BUNDLE_IDENTIFIER, INFOPLIST_KEY_CFBundleDisplayName',
        (source) => rewriteXcodeProject(
          source,
          bundleId: identity.bundleId,
          displayName: identity.displayName,
        ),
      );
    // The integration rig builds `--flavor fixtures`, which Xcode resolves
    // through a scheme of that name over the `<mode>-<flavor>` build
    // configurations. The flavor rewrite joins the identity one on the same
    // FileEdit: two changes to one file would each be computed from the
    // bytes before the other landed.
    final flavored = config.scripts.contains('integration');
    if (flavored) {
      project.set('flavored build configurations', addFlavorConfigurations);
    }
    final podfile = FileEdit(app.iosPodfile);
    if (flavored) {
      podfile.set('flavored build configurations', mapFlavorConfigurations);
    }
    return [
      ?plist.change,
      ?project.change,
      ?podfile.change,
      ..._localizedNames(app, identity),
      if (flavored) ..._flavorSchemes(app),
    ];
  }

  /// One shared scheme per flavor, derived from the project's own
  /// `Runner.xcscheme`.
  ///
  /// An app whose project has no shared scheme gets none: the scheme carries
  /// this project's blueprint identifiers, and carina has nothing to derive
  /// them from.
  List<SyncChange> _flavorSchemes(TargetApp app) {
    final runner = File(app.iosScheme('Runner'));
    if (!runner.existsSync()) return const [];
    final source = runner.readAsStringSync();
    return [
      for (final flavor in integrationFlavors)
        ?(FileEdit(app.iosScheme(flavor), createIfAbsent: true)
              ..set('$flavor scheme', (current) {
                final scheme = flavorScheme(source, flavor: flavor);
                return current == scheme ? null : scheme;
              }))
            .change,
    ];
  }

  /// Writes `app.display_names` into the `.lproj` directories the app has.
  ///
  /// A declared locale with no directory is reported rather than created:
  /// adding an `.lproj` registers the locale with iOS, which is a project
  /// decision the app author makes.
  List<SyncChange> _localizedNames(TargetApp app, CarinaAppIdentity identity) {
    final present = {
      for (final dir in app.iosLprojDirs)
        p.basenameWithoutExtension(dir.path): dir.path,
    };
    final changes = <SyncChange>[];
    for (final locale in identity.displayNames.keys.toList()..sort()) {
      final dir = present[locale];
      if (dir == null) {
        changes.add(
          SyncChange.note(
            p.join(app.root, 'ios', 'Runner', '$locale.lproj'),
            'carina.yaml declares the $locale display name, which this app '
            'has no $locale.lproj directory for',
          ),
        );
        continue;
      }
      final strings =
          FileEdit(p.join(dir, 'InfoPlist.strings'), createIfAbsent: true)..set(
            'CFBundleDisplayName',
            (source) => _stringsEntry(source, identity.displayNames[locale]!),
          );
      final change = strings.change;
      if (change != null) changes.add(change);
    }
    return changes;
  }
}

/// Sets `CFBundleDisplayName` in a `.strings` file, appending the entry when
/// the file does not carry it yet — which is every one of them, because
/// `flutter create` leaves them empty.
String? _stringsEntry(String source, String value) {
  final entry = '"CFBundleDisplayName" = "$value";';
  final match = _entry.firstMatch(source);
  if (match != null) {
    return match[0] == entry
        ? null
        : source.replaceRange(match.start, match.end, entry);
  }
  final head = source.trimRight();
  return head.isEmpty ? '$entry\n' : '$head\n$entry\n';
}

final _entry = RegExp(r'^"CFBundleDisplayName" = "[^"]*";', multiLine: true);
