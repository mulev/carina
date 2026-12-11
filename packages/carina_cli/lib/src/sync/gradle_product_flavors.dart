import 'fixture_flavors.dart';

/// Declares the integration rig's product flavors in [source], an Android
/// module's Kotlin build script, or returns null when it already declares
/// flavors of its own.
///
/// An app that already has a `productFlavors` block has made this decision
/// itself; carina adds nothing beside it. That is also what keeps a second
/// `carina sync` from writing.
///
/// The block goes at the top of the `android { }` block. A script with no
/// such block is not an Android module, and is left alone.
String? addProductFlavors(String source) {
  if (source.contains('productFlavors')) return null;
  final lines = source.split('\n');
  final opening = lines.indexWhere((line) => line.trimRight() == 'android {');
  if (opening == -1) return null;
  return (lines..insertAll(opening + 1, _declaration)).join('\n');
}

/// The two flavors, identical but for the name the fixtures are gated on.
///
/// Nothing in them may diverge — same applicationId, same signing, same
/// manifest — so a `$storeFlavor` build is the build the app produced before
/// any flavor existed.
final List<String> _declaration = [
  '    // Two flavors, identical configuration. Their only job is to give the',
  '    // integration-test fixtures a name to be excluded from: pubspec\'s',
  '    // `flavors: [$fixtureFlavor]` keeps an asset out of every build that',
  '    // does not name `$fixtureFlavor`. Nothing here may diverge, so a',
  '    // `$storeFlavor` build is the build this app produced before any',
  '    // flavor existed.',
  '    flavorDimensions += "$fixtureFlavor"',
  '',
  '    productFlavors {',
  for (final flavor in integrationFlavors) ...[
    '        create("$flavor") {',
    '            dimension = "$fixtureFlavor"',
    '        }',
  ],
  '    }',
  '',
];
