import 'package:carina_cli/src/sync/gradle_test_dependencies.dart';
import 'package:test/test.dart';

/// What `flutter create` writes, verbatim: no `dependencies` block at all.
const _flutterScript = '''
plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "dev.madbunnies.carina_example"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    defaultConfig {
        applicationId = "dev.madbunnies.carina_example"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
}

flutter {
    source = "../.."
}
''';

/// An app that already carries a `dependencies` block, fablum's shape, with
/// entries this rewrite must leave alone.
const _blockWithOtherEntries = '''
plugins {
    id("com.android.application")
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.google.ai.edge.litert:litert:2.1.4")
}

flutter {
    source = "../.."
}
''';

/// The same block, already declaring JUnit.
const _blockWithJunit = '''
dependencies {
    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.14.1")
}
''';

int _occurrencesOf(String needle, String source) =>
    needle.allMatches(source).length;

void main() {
  group('addJunitTestDependency', () {
    test('appends a block to a script that has none', () {
      final rewritten = addJunitTestDependency(_flutterScript)!;

      expect(rewritten, startsWith(_flutterScript));
      expect(rewritten, contains('dependencies {'));
      expect(
        _occurrencesOf('testImplementation("junit:junit:4.13.2")', rewritten),
        1,
      );
    });

    test('leaves a script that already declares JUnit alone', () {
      expect(addJunitTestDependency(_blockWithJunit), isNull);
    });

    test('inserts the line into a block that already holds entries', () {
      final rewritten = addJunitTestDependency(_blockWithOtherEntries)!;

      expect(
        rewritten,
        contains('coreLibraryDesugaring("com.android.tools:desugar_jdk_libs'),
      );
      expect(
        rewritten,
        contains('implementation("com.google.ai.edge.litert:litert:2.1.4")'),
      );
      expect(_occurrencesOf('dependencies {', rewritten), 1);
      expect(
        rewritten,
        contains(
          'dependencies {\n'
          '    testImplementation("junit:junit:4.13.2")\n'
          '    coreLibraryDesugaring(',
        ),
      );
    });

    test('is a no-op the second time it is applied', () {
      final once = addJunitTestDependency(_flutterScript)!;

      expect(addJunitTestDependency(once), isNull);
      expect(
        addJunitTestDependency(addJunitTestDependency(_blockWithOtherEntries)!),
        isNull,
      );
    });
  });
}
