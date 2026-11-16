package io.github.botrops1.surecompanion

import android.content.Intent
import android.os.Bundle
import android.os.SystemClock
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity (not FlutterActivity): the fingerprint / screen-lock
// prompt of the app lock (local_auth) needs a FragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    // What a home-screen widget asked for (issue #30), until the app takes it.
    private var pendingWidgetAction: Map<String, String>? = null
    private var widgetsChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Only for a fresh start: after the system recreates the activity the same
        // widget tap must not be done again.
        if (savedInstanceState == null) {
            pendingWidgetAction = widgetActionOf(intent)
        }
    }

    // The app is already running and a widget was tapped (the activity is singleTop).
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val action = widgetActionOf(intent) ?: return
        val channel = widgetsChannel
        if (channel != null) {
            channel.invokeMethod("launchAction", action)
        } else {
            pendingWidgetAction = action
        }
    }

    private fun widgetActionOf(intent: Intent?): Map<String, String>? {
        val i = intent ?: return null
        return when (i.action) {
            WidgetData.ACTION_ADD -> mapOf("kind" to "add")
            WidgetData.ACTION_SHORTCUT -> {
                val id = i.getStringExtra(WidgetData.EXTRA_SHORTCUT_ID)
                if (id.isNullOrEmpty()) null else mapOf("kind" to "shortcut", "shortcutId" to id)
            }
            else -> null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Home-screen widgets (issue #30): the app hands over what they show, and
        // asks what the widget that started it wanted.
        val widgets = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "io.github.botrops1.surecompanion/widgets"
        )
        widgetsChannel = widgets
        widgets.setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val json = call.argument<String>("json")
                    val raw = call.argument<Map<*, *>>("tiles")
                    if (json == null) {
                        result.error("bad_arguments", "json is missing", null)
                    } else {
                        val tiles = HashMap<String, ByteArray>()
                        raw?.forEach { (key, value) ->
                            if (key is String && value is ByteArray) tiles[key] = value
                        }
                        WidgetData.save(applicationContext, json, tiles)
                        result.success(null)
                    }
                }
                "takeLaunchAction" -> {
                    val action = pendingWidgetAction
                    pendingWidgetAction = null
                    result.success(action)
                }
                else -> result.notImplemented()
            }
        }
        // While the app lock is on, the window is marked secure: Android shows a
        // blank card in the recent-apps view and blocks screenshots (plan 10).
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "io.github.botrops1.surecompanion/screen_privacy"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setSecure" -> {
                    val secure = call.argument<Boolean>("secure") ?: false
                    if (secure) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        // The app lock's grace period (issue #16) needs a clock that counts the time
        // the phone slept and that changing the phone's time cannot move.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "io.github.botrops1.surecompanion/boot_clock"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "elapsedRealtime" -> result.success(SystemClock.elapsedRealtime())
                else -> result.notImplemented()
            }
        }
    }
}
