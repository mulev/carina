/// The JUnit artifact a generated app's Kotlin unit test compiles against.
///
/// Pinned rather than ranged: a generated app's first `./validate run
/// phase-exit` resolves the same artifact on every machine.
const _junitDependency = 'testImplementation("junit:junit:4.13.2")';

/// Declares the JUnit test dependency in [source], an Android module's Kotlin
/// build script, or returns null when it is already declared.
///
/// Any `junit:junit` coordinate counts as declared — an app that pinned 4.12
/// is left alone rather than handed a second, conflicting entry. That is what
/// makes the second `carina sync` on a synced tree write nothing.
///
/// A `dependencies {` opener is recognised only at column zero, so the nested
/// block inside a `buildscript { }` cannot absorb the line.
String? addJunitTestDependency(String source) {
  if (source.contains('junit:junit')) return null;
  final lines = source.split('\n');
  final opening = lines.indexWhere(
    (line) => line.trimRight() == 'dependencies {',
  );
  if (opening == -1) {
    final body = source.endsWith('\n') ? source : '$source\n';
    return '$body\ndependencies {\n    $_junitDependency\n}\n';
  }
  return (lines..insert(opening + 1, '    $_junitDependency')).join('\n');
}
