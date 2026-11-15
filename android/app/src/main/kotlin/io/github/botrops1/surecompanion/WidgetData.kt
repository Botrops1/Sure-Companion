package io.github.botrops1.surecompanion

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import org.json.JSONObject
import java.io.File
import java.math.BigDecimal
import java.text.NumberFormat
import java.util.Currency
import java.util.Locale

/** A shortcut as the widgets know it: only an id and the button's text. */
data class WidgetShortcutInfo(val id: String, val label: String)

/** An account as the balance widget knows it. [balance] is null while the app lock is on. */
data class WidgetAccountInfo(
    val id: String,
    val name: String,
    val currency: String,
    val digits: Int,
    val balance: Long?,
)

/**
 * Everything the three home-screen widgets (issue #30) read and write.
 *
 * The app (Dart) hands over one JSON text and one PNG per shortcut through the
 * "widgets" method channel in MainActivity. They are kept in this app's private
 * storage, NOT in the encrypted database: a widget is drawn by Android without
 * starting the app, so it cannot open the database. With the app lock on the
 * JSON holds no balances at all (see lib/domain/widget_snapshot.dart).
 *
 * Nothing here is ever logged.
 */
object WidgetData {
    const val ACTION_ADD = "io.github.botrops1.surecompanion.WIDGET_ADD"
    const val ACTION_SHORTCUT = "io.github.botrops1.surecompanion.WIDGET_SHORTCUT"
    const val EXTRA_SHORTCUT_ID = "shortcut_id"

    private const val PREFS = "sure_companion_widgets"
    private const val KEY_SNAPSHOT = "snapshot"
    private const val TILE_DIR = "widget_tiles"

    private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    // ---- what the app wrote -------------------------------------------------

    fun snapshot(c: Context): JSONObject? {
        val text = prefs(c).getString(KEY_SNAPSHOT, null) ?: return null
        return try {
            JSONObject(text)
        } catch (e: Exception) {
            null
        }
    }

    fun shortcuts(c: Context): List<WidgetShortcutInfo> {
        val array = snapshot(c)?.optJSONArray("shortcuts") ?: return emptyList()
        val list = ArrayList<WidgetShortcutInfo>()
        for (i in 0 until array.length()) {
            val o = array.optJSONObject(i) ?: continue
            val id = o.optString("id")
            if (id.isEmpty()) continue
            list.add(WidgetShortcutInfo(id, o.optString("label")))
        }
        return list
    }

    fun accounts(c: Context): List<WidgetAccountInfo> {
        val array = snapshot(c)?.optJSONArray("accounts") ?: return emptyList()
        val list = ArrayList<WidgetAccountInfo>()
        for (i in 0 until array.length()) {
            val o = array.optJSONObject(i) ?: continue
            val id = o.optString("id")
            if (id.isEmpty()) continue
            list.add(
                WidgetAccountInfo(
                    id = id,
                    name = o.optString("name"),
                    currency = o.optString("currency"),
                    digits = o.optInt("digits", 2),
                    balance = if (o.isNull("balance")) null else o.optLong("balance"),
                )
            )
        }
        return list
    }

    fun isLocked(c: Context): Boolean = snapshot(c)?.optBoolean("locked", false) ?: false

    /** When the server last confirmed the balances (epoch millis), or null. */
    fun balancesAt(c: Context): Long? {
        val s = snapshot(c) ?: return null
        return if (s.isNull("balancesAt")) null else s.optLong("balancesAt")
    }

    fun locale(c: Context): String = snapshot(c)?.optString("locale", "en") ?: "en"

    // ---- storing what the app sends -----------------------------------------

    private fun safeFileName(id: String): String? =
        if (id.isNotEmpty() && id.all { it.isLetterOrDigit() || it == '-' || it == '_' }) id else null

    private fun tileFile(c: Context, id: String): File? {
        val name = safeFileName(id) ?: return null
        return File(File(c.filesDir, TILE_DIR), "$name.png")
    }

    fun save(c: Context, json: String, tiles: Map<String, ByteArray>) {
        val dir = File(c.filesDir, TILE_DIR)
        dir.mkdirs()
        val keep = HashSet<String>()
        for ((id, bytes) in tiles) {
            val file = tileFile(c, id) ?: continue
            file.writeBytes(bytes)
            keep.add(file.name)
        }
        dir.listFiles()?.forEach { if (it.name !in keep) it.delete() }
        prefs(c).edit().putString(KEY_SNAPSHOT, json).apply()
        refreshAll(c)
    }

    fun tile(c: Context, id: String): Bitmap? {
        val file = tileFile(c, id) ?: return null
        return if (file.exists()) BitmapFactory.decodeFile(file.path) else null
    }

    // ---- which shortcut / accounts a widget was set up with ------------------

    fun singleShortcut(c: Context, widgetId: Int): String? =
        prefs(c).getString("single_$widgetId", null)

    fun setSingleShortcut(c: Context, widgetId: Int, shortcutId: String) {
        prefs(c).edit().putString("single_$widgetId", shortcutId).apply()
    }

    fun balanceAccounts(c: Context, widgetId: Int): List<String> =
        (prefs(c).getString("balance_$widgetId", null) ?: "")
            .split(',').filter { it.isNotEmpty() }

    fun setBalanceAccounts(c: Context, widgetId: Int, ids: List<String>) {
        prefs(c).edit().putString("balance_$widgetId", ids.joinToString(",")).apply()
    }

    fun forget(c: Context, widgetIds: IntArray) {
        val editor = prefs(c).edit()
        for (id in widgetIds) {
            editor.remove("single_$id")
            editor.remove("balance_$id")
        }
        editor.apply()
    }

    // ---- redrawing ----------------------------------------------------------

    fun refreshAll(c: Context) {
        val manager = AppWidgetManager.getInstance(c)
        for (id in manager.getAppWidgetIds(ComponentName(c, ShortcutsStripWidget::class.java))) {
            ShortcutsStripWidget.render(c, manager, id)
        }
        for (id in manager.getAppWidgetIds(ComponentName(c, SingleShortcutWidget::class.java))) {
            SingleShortcutWidget.render(c, manager, id)
        }
        for (id in manager.getAppWidgetIds(ComponentName(c, BalanceWidget::class.java))) {
            BalanceWidget.render(c, manager, id)
        }
    }

    // ---- what a tap does ----------------------------------------------------

    private fun pending(c: Context, intent: Intent): PendingIntent =
        PendingIntent.getActivity(
            c,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    // The component is MainActivity itself, so a running app is brought to the
    // front (the activity is singleTop and its task is found by that component)
    // instead of a second copy being started.
    private fun appIntent(c: Context): Intent =
        Intent(c, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)

    /** "Add transaction": the app opens its empty entry form. */
    fun addPending(c: Context): PendingIntent =
        pending(
            c,
            appIntent(c).setAction(ACTION_ADD).setData(Uri.parse("surecompanion://widget/add")),
        )

    /** One shortcut: the app does what a tap on that shortcut does. */
    fun shortcutPending(c: Context, shortcutId: String): PendingIntent =
        pending(
            c,
            appIntent(c)
                .setAction(ACTION_SHORTCUT)
                .setData(Uri.parse("surecompanion://widget/shortcut/" + Uri.encode(shortcutId)))
                .putExtra(EXTRA_SHORTCUT_ID, shortcutId),
        )

    /** Just open the app (the balance widget). */
    fun openAppPending(c: Context): PendingIntent =
        pending(c, appIntent(c).setAction(Intent.ACTION_MAIN))

    // ---- money --------------------------------------------------------------

    /** The amount as text, in the number format the app uses. Display only. */
    fun formatMoney(cents: Long, digits: Int, currency: String, localeName: String): String {
        val locale = Locale.forLanguageTag(localeName.replace('_', '-'))
        val format = NumberFormat.getCurrencyInstance(locale)
        try {
            format.currency = Currency.getInstance(currency)
        } catch (e: IllegalArgumentException) {
            // An unknown code: keep the locale's own currency symbol.
        }
        format.minimumFractionDigits = digits
        format.maximumFractionDigits = digits
        return format.format(BigDecimal.valueOf(cents).movePointLeft(digits))
    }
}
