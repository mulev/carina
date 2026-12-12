package dev.madbunnies.fablum

import android.content.Intent
import android.os.Bundle
import androidx.activity.enableEdgeToEdge
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterFragmentActivity() {
    private var fileImportChannel: FileImportChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // androidx enableEdgeToEdge() should run before the content view is
        // set; FlutterFragmentActivity.onCreate() sets it (and runs the
        // engine's legacy bar-styling). The app's transparent
        // SystemUiOverlayStyle later determines the final bar colours.
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        BookClassifierChannel(messenger, this)
        fileImportChannel = FileImportChannel(messenger, applicationContext)
        fileImportChannel?.handleColdStartIntent(intent)
        // Stub: prevents MissingPluginException on receiveBroadcastStream().
        // iOS forwards real shake events; Android has no shake detection yet.
        EventChannel(messenger, "dev.madbunnies.fablum/shake")
            .setStreamHandler(NoOpStreamHandler)
    }

    private object NoOpStreamHandler : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {}
        override fun onCancel(arguments: Any?) {}
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        fileImportChannel?.handleWarmStartIntent(intent)
    }
}
