package dev.madbunnies.carina_example

import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * The app's Android entry point, asserted off the main source set.
 *
 * A JVM unit test cannot load `MainActivity` itself: its superclass lives in
 * the Flutter embedding, which is not on the unit-test classpath, and putting
 * it there means pinning an engine artifact to a commit hash. So this reads
 * the source the app ships, which still fails when the activity is renamed,
 * moved out of the main source set, stops extending FlutterActivity, or stops
 * being the one the manifest launches.
 */
class MainActivityTest {
    @Test
    fun `the manifest launches the MainActivity the main source set declares`() {
        val module = moduleDirectory()
        val activity = File(module, "src/main/kotlin")
            .walkTopDown()
            .firstOrNull { it.name == "MainActivity.kt" }

        assertTrue("src/main/kotlin must hold MainActivity.kt", activity != null)
        assertTrue(
            "MainActivity must extend FlutterActivity",
            activity!!.readText().contains(": FlutterActivity()"),
        )
        assertTrue(
            "AndroidManifest.xml must launch .MainActivity",
            File(module, "src/main/AndroidManifest.xml")
                .readText()
                .contains("android:name=\".MainActivity\""),
        )
    }
}

/**
 * The `android/app` directory, from wherever the JVM was started.
 *
 * Gradle runs unit tests with the module directory as the working directory;
 * some IDE runners use the repo root instead. Accept either.
 */
private fun moduleDirectory(): File {
    val start = File(System.getProperty("user.dir") ?: ".").absoluteFile
    var directory: File? = start
    while (directory != null) {
        for (candidate in listOf(directory, File(directory, "android/app"))) {
            if (File(candidate, "src/main/AndroidManifest.xml").exists()) return candidate
        }
        directory = directory.parentFile
    }
    error("android/app not found from $start")
}
