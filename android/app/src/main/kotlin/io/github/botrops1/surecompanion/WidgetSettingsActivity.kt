package io.github.botrops1.surecompanion

import android.appwidget.AppWidgetManager
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Bundle
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/**
 * The settings of one widget (decision Q40), shown when it is added and by
 * "Settings" on a long press. The screen itself is Flutter
 * (`lib/ui/widget_settings_screen.dart`), so it looks like the app. It runs on
 * its own, without the app's database, key or network: it sees only the file the
 * app wrote for the widgets ([WidgetData]).
 */
class WidgetSettingsActivity : FlutterActivity() {
    private var widgetId = AppWidgetManager.INVALID_APPWIDGET_ID
    private var kind = WidgetKind.MAIN

    override fun onCreate(savedInstanceState: Bundle?) {
        // Leaving without saving means: do not add the widget.
        setResult(RESULT_CANCELED)
        widgetId = intent?.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID
        kind = WidgetData.kindOf(this, widgetId)
        super.onCreate(savedInstanceState)
        // With the app lock on, names stay out of screenshots here too (plan 10).
        if (WidgetData.isLocked(this)) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) finish()
    }

    override fun getDartEntrypointFunctionName(): String = "widgetSettingsMain"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        // Without super: this screen needs none of the app's plugins.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "io.github.botrops1.surecompanion/widget_settings",
        ).setMethodCallHandler { call, result ->
            val config = call.argument<String>("config")?.let { WidgetConfig.parse(it) }
            when (call.method) {
                "load" -> result.success(
                    mapOf(
                        "snapshot" to WidgetData.snapshot(this)?.toString(),
                        "config" to WidgetData.config(this, widgetId, kind).toJson(),
                        "tiles" to WidgetData.shortcuts(this)
                            .mapNotNull { s -> WidgetData.tileBytes(this, s.id)?.let { s.id to it } }
                            .toMap(),
                    ),
                )
                "preview" -> result.success(if (config == null) null else preview(config))
                "save" -> {
                    if (config == null) {
                        result.error("bad_arguments", "config is missing", null)
                    } else {
                        WidgetData.setConfig(this, widgetId, config)
                        WidgetRenderer.update(this, AppWidgetManager.getInstance(this), widgetId, kind)
                        setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
                        result.success(null)
                        finish()
                    }
                }
                "close" -> {
                    result.success(null)
                    finish()
                }
                else -> result.notImplemented()
            }
        }
    }

    /** The widget as the home screen will show it, at its size now, and how much of [config] fits. */
    private fun preview(config: WidgetConfig): Map<String, Any?> {
        val size = WidgetData.size(this, AppWidgetManager.getInstance(this), widgetId)
            ?: WidgetSize(kind.widthDp, kind.heightDp)
        val (balances, buttons) = WidgetRenderer.leftOut(this, config, size)
        return mapOf(
            "width" to size.widthDp,
            "height" to size.heightDp,
            "hiddenBalances" to balances,
            "hiddenButtons" to buttons,
            "picture" to picture(config, size),
        )
    }

    private fun picture(config: WidgetConfig, size: WidgetSize): ByteArray? = try {
        val density = resources.displayMetrics.density
        val width = (size.widthDp * density).toInt()
        val height = (size.heightDp * density).toInt()
        val parent = FrameLayout(this)
        val view = WidgetRenderer.build(this, config, size).apply(this, parent)
        view.measure(
            View.MeasureSpec.makeMeasureSpec(width, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(height, View.MeasureSpec.EXACTLY),
        )
        view.layout(0, 0, width, height)
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
        bitmap.recycle()
        out.toByteArray()
    } catch (e: Exception) {
        // The settings work without the picture.
        null
    }
}
