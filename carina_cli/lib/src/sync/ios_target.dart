import 'dart:io';

import 'package:path/path.dart' as p;

import '../doctor/target_app.dart';
import '../schema/carina_yaml.dart';
import 'file_edit.dart';
import 'plist_rewrite.dart';
import 'sync_report.dart';
import 'sync_target.dart';
import 'xcode_project_rewrite.dart';

/// Writes the app identity into the iOS runner.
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
    return [?plist.change, ?project.change, ..._localizedNames(app, identity)];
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
