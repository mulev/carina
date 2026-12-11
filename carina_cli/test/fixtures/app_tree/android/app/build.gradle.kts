import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.firebase-perf")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "dev.madbunnies.fablum"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "dev.madbunnies.fablum"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // flutter_readium requires minSdk >= 24
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Publishes the car browse source at process start; the headless engine
        // behind it boots on the first Android Auto browse. The manifest keeps
        // Flutter's ${applicationName} placeholder; this points it at the car host.
        manifestPlaceholders["applicationName"] = "dev.madbunnies.fablum.FablumCarApplication"
        resourceConfigurations += listOf(
            "ar", "be", "bg", "bs", "ca", "cs", "cy", "da", "de", "el",
            "en", "es", "et", "eu", "fi", "fr", "ga", "gl", "he", "hi",
            "hr", "hu", "id", "is", "it", "ja", "ko", "lb", "lt", "lv",
            "mk", "mt", "nb", "nl", "pl", "pt", "pt-rBR", "ro", "ru", "sk",
            "sl", "sq", "sr", "sv", "th", "tr", "uk", "ur", "vi", "zh", "zh-rTW"
        )
    }

    // Two flavors, identical configuration. Their only job is to give the
    // integration-test fixtures a name to be excluded from: pubspec's
    // `flavors: [fixtures]` keeps an asset out of every build that does not
    // name `fixtures`. Nothing here may diverge — same applicationId, same
    // Firebase config, same signing, same manifest placeholders — so a
    // `prod` build is byte-for-byte the build this app shipped before.
    flavorDimensions += "fixtures"

    productFlavors {
        create("prod") {
            dimension = "fixtures"
        }
        create("fixtures") {
            dimension = "fixtures"
        }
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = keystoreProperties["storeFile"]?.let { file(it as String) }
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            if (keystorePropertiesFile.exists()) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }

    androidResources {
        noCompress += listOf("tflite")
    }

    packaging {
        jniLibs {
            useLegacyPackaging = false
        }
    }

    testOptions {
        unitTests.isReturnDefaultValues = true
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.google.ai.edge.litert:litert:2.1.4")
    implementation("com.google.ai.edge.litert:litert-metadata:1.4.2")
    // A floor, not an edge: nothing here imports DataStore. Both routes that
    // pull it in — shared_preferences_android and firebase-sessions — resolve
    // datastore-core to 1.2.0, whose libdatastore_shared_counter.so has a
    // GNU_RELRO segment that is not 16 KB-terminated. That alone puts the whole
    // app into Android's page-size compat mode. 1.2.1 ships a repaired prebuilt,
    // and its atomic-group constraints carry the sibling modules with it.
    // Detail: docs/04-development/dependencies.md
    constraints {
        implementation("androidx.datastore:datastore-core:1.2.1")
    }

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.14.1")
    testImplementation("org.mockito:mockito-core:5.17.0")
    testImplementation("org.mockito.kotlin:mockito-kotlin:5.4.0")
    testImplementation("io.flutter:flutter_embedding_debug:1.0.0-587c18f873b8ab57330422bce09047420d9c7f42")
}
