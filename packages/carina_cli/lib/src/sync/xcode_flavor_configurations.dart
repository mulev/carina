import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'fixture_flavors.dart';

/// Declares the integration rig's flavored build configurations in [source],
/// an Xcode project file, or returns null when they are already there.
///
/// Flutter resolves an iOS flavor to a build configuration named
/// `<mode>-<flavor>`, so each of the project's `Debug`, `Release` and
/// `Profile` configurations gains one copy per flavor, in every configuration
/// list that holds it. A copy is the original's settings verbatim — including
/// its `baseConfigurationReference`, which is why no new `.xcconfig` is
/// needed — under a new name and a new object identifier.
///
/// The plain configurations stay beside them: `Runner.xcscheme` still points
/// at those, so a flavorless `flutter build` keeps working.
String? addFlavorConfigurations(String source) {
  if (source.contains('name = "Debug-$fixtureFlavor";')) return null;
  final section = _section.firstMatch(source);
  if (section == null) return null;

  final copies = StringBuffer();
  var rewritten = source;
  for (final entry in _configuration.allMatches(section.group(1)!)) {
    final id = entry.group(1)!;
    final name = entry.group(2)!;
    if (!_modes.contains(name)) continue;
    for (final flavor in integrationFlavors) {
      final copy = _identifier('$id$flavor', rewritten);
      copies
        ..writeln('\t\t$copy /* $name-$flavor */ = {')
        ..write(
          entry
              .group(3)!
              .replaceFirst(
                '\t\t\tname = $name;',
                '\t\t\tname = "$name-$flavor";',
              ),
        )
        ..writeln('\t\t};');
      // The list entry goes in beside the original, so a configuration list
      // reads Debug, Debug-prod, Debug-fixtures — the order Xcode shows.
      rewritten = rewritten.replaceAll(
        '\t\t\t\t$id /* $name */,\n',
        '\t\t\t\t$id /* $name */,\n\t\t\t\t$copy /* $name-$flavor */,\n',
      );
    }
  }
  if (copies.isEmpty) return null;
  return rewritten.replaceFirst(_sectionEnd, '$copies$_sectionEnd');
}

/// An object identifier no other object in [source] carries.
///
/// Derived from the original's, so the same project rewritten twice yields
/// the same project rather than a diff of renumbered objects.
String _identifier(String seed, String source) {
  for (var salt = 0; ; salt++) {
    final id = md5
        .convert(utf8.encode('$seed$salt'))
        .toString()
        .substring(0, 24)
        .toUpperCase();
    if (!source.contains(id)) return id;
  }
}

const _modes = {'Debug', 'Release', 'Profile'};
const _sectionEnd = '/* End XCBuildConfiguration section */';
final _section = RegExp(
  r'/\* Begin XCBuildConfiguration section \*/\n(.*?)'
  r'/\* End XCBuildConfiguration section \*/',
  dotAll: true,
);
final _configuration = RegExp(
  r'^\t\t([0-9A-F]{24}) /\* (\w+) \*/ = \{\n(.*?)^\t\t\};\n',
  multiLine: true,
  dotAll: true,
);
