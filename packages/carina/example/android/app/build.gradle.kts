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

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "dev.madbunnies.carina_example"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Two flavors, identical configuration. Their only job is to give the
    // integration-test fixtures a name to be excluded from: pubspec's
    // `flavors: [fixtures]` keeps an asset out of every build that does not
    // name `fixtures`. Nothing here may diverge — same applicationId, same
    // signing, same manifest — so a `prod` build is the build this app
    // produced before any flavor existed.
    flavorDimensions += "fixtures"

    productFlavors {
        create("prod") {
            dimension = "fixtures"
        }
        create("fixtures") {
            dimension = "fixtures"
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

// JUnit arrives transitively through `project :integration_test`
// (androidx.test:runner -> junit:junit:4.12), which is neither this module's
// choice nor pinned. Declare it, with the coordinate `carina sync` writes for
// the native facet, so the unit task resolves the same artifact everywhere.
dependencies {
    testImplementation("junit:junit:4.13.2")
}
