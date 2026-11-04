import 'fixture_flavors.dart';

/// Maps the flavored build configurations to a CocoaPods build type in
/// [source], an app's `Podfile`, or returns null when they are already
/// mapped.
///
/// CocoaPods writes one `.xcconfig` per configuration named in the
/// `project 'Runner'` map. A configuration it was not told about gets no Pods
/// settings at all, and the link step then fails on a build that looked
/// correctly declared everywhere else.
///
/// A Podfile with no map is left alone: Flutter's template always writes one,
/// and a file that has none is not a file carina understands.
String? mapFlavorConfigurations(String source) {
  final map = _projectMap.firstMatch(source);
  if (map == null) return null;
  final entries = [
    for (final flavor in integrationFlavors)
      for (final mode in _buildTypes.entries)
        "  '${mode.key}-$flavor' => :${mode.value},",
  ].where((entry) => !source.contains(entry.trim())).toList();
  if (entries.isEmpty) return null;
  return source.replaceFirst(
    map.group(0)!,
    '${map.group(1)!}${entries.join('\n')}\n}',
  );
}

/// What each build mode means to CocoaPods. `Profile` is a release build.
const _buildTypes = {
  'Debug': 'debug',
  'Profile': 'release',
  'Release': 'release',
};
final _projectMap = RegExp(r"(project 'Runner', \{\n(?:.*\n)*?)\}");
