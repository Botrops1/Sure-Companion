package io.github.botrops1.surecompanion

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import org.json.JSONObject
import java.io.File
import java.math.BigDecimal
import java.text.NumberFormat
import java.util.Currency
import java.util.Locale

/** How big a widget is on the home screen now, in dp (issue #67). */
data class WidgetSize(val widthDp: Int, val heightDp: Int)

/** A shortcut as the widgets know it: only an id and the button's text. */
data class WidgetShortcutInfo(val id: String, val label: String)

/** An account as the widgets know it. [balance] is null while the app lock is on. */
data class WidgetAccountInfo(
    val id: String,
    val name: String,
    val currency: String,
    val digits: Int,
    val balance: Long?,
)

/**
 * Everything the home-screen widgets (issue #30) read and write.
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
    const val ACTION_DRAFTS = "io.github.botrops1.surecompanion.WIDGET_DRAFTS"
    const val ACTION_ACCOUNT = "io.github.botrops1.surecompanion.WIDGET_ACCOUNT"
    const val EXTRA_ACCOUNT_ID = "account_id"

    private const val PREFS = "sure_companion_widgets"
    private const val KEY_SNAPSHOT = "snapshot"
    private const val TILE_DIR = "widget_tiles"

    /** Width of a tile file (`widgetTilePx` in lib/ui/widget_tiles.dart). */
    private const val TILE_PX = 256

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

    /** How many drafts wait in the app (issue #57). Only a number, also while the app lock is on. */
    fun draftCount(c: Context): Int = snapshot(c)?.optInt("drafts", 0) ?: 0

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

    /** The picture of a shortcut, to be shown [dp] wide: at half size where that is sharp enough, to save memory. */
    fun tile(c: Context, id: String, dp: Int): Bitmap? {
        val file = tileFile(c, id) ?: return null
        if (!file.exists()) return null
        val options = BitmapFactory.Options()
        if (dp * c.resources.displayMetrics.density <= TILE_PX / 2) options.inSampleSize = 2
        return BitmapFactory.decodeFile(file.path, options)
    }

    fun tileBytes(c: Context, id: String): ByteArray? =
        tileFile(c, id)?.takeIf { it.exists() }?.readBytes()

    // ---- what a widget shows --------------------------------------------------

    /** What was chosen in the widget's settings, or what a widget without a choice shows. */
    fun config(c: Context, widgetId: Int, kind: WidgetKind): WidgetConfig =
        prefs(c).getString("config_$widgetId", null)?.let { WidgetConfig.parse(it) }
            ?: WidgetConfig.initial(c, widgetId, kind)

    fun setConfig(c: Context, widgetId: Int, config: WidgetConfig) {
        prefs(c).edit().putString("config_$widgetId", config.toJson()).apply()
    }

    // The choices of widgets placed before decision Q40. Only read.

    fun oldSingle(c: Context, widgetId: Int): String? = prefs(c).getString("single_$widgetId", null)

    fun oldAccounts(c: Context, widgetId: Int): List<String> =
        (prefs(c).getString("balance_$widgetId", null) ?: "").split(',').filter { it.isNotEmpty() }

    /** Total was what a balance widget did when nothing else was chosen. */
    fun oldTotal(c: Context, widgetId: Int): Boolean =
        prefs(c).getString("balance_mode_$widgetId", null) != "each"

    fun oldNames(c: Context, widgetId: Int): Boolean = prefs(c).getBoolean("names_$widgetId", true)

    fun forget(c: Context, widgetIds: IntArray) {
        val editor = prefs(c).edit()
        for (id in widgetIds) OLD_AND_NEW_KEYS.forEach { editor.remove(it + id) }
        editor.apply()
    }

    private val OLD_AND_NEW_KEYS = listOf("config_", "names_", "single_", "balance_", "balance_mode_")

    // ---- redrawing ----------------------------------------------------------

    private val PROVIDERS = mapOf(
        WidgetKind.MAIN to ShortcutsStripWidget::class.java,
        WidgetKind.SMALL to SingleShortcutWidget::class.java,
        WidgetKind.BALANCE to BalanceWidget::class.java,
    )

    fun refreshAll(c: Context) {
        val manager = AppWidgetManager.getInstance(c)
        for ((kind, provider) in PROVIDERS) {
            for (id in manager.getAppWidgetIds(ComponentName(c, provider))) {
                WidgetRenderer.update(c, manager, id, kind)
            }
        }
    }

    fun kindOf(c: Context, widgetId: Int): WidgetKind {
        val name = AppWidgetManager.getInstance(c).getAppWidgetInfo(widgetId)?.provider?.className
        return PROVIDERS.entries.firstOrNull { it.value.name == name }?.key ?: WidgetKind.MAIN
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

    /** The drafts button: the app opens the oldest draft (or just its home screen). */
    fun draftsPending(c: Context): PendingIntent =
        pending(
            c,
            appIntent(c).setAction(ACTION_DRAFTS).setData(Uri.parse("surecompanion://widget/drafts")),
        )

    /** The balance of one account: the app opens a new entry with that account chosen. */
    fun accountPending(c: Context, accountId: String): PendingIntent =
        pending(
            c,
            appIntent(c)
                .setAction(ACTION_ACCOUNT)
                .setData(Uri.parse("surecompanion://widget/account/" + Uri.encode(accountId)))
                .putExtra(EXTRA_ACCOUNT_ID, accountId),
        )

    /** Just open the app (a total, or the empty parts of a widget). */
    fun openAppPending(c: Context): PendingIntent =
        pending(c, appIntent(c).setAction(Intent.ACTION_MAIN))

    // ---- sizes ---------------------------------------------------------------

    /**
     * The widget's size now, or null before Android has told it. Android gives a
     * range: in portrait the width is the smallest and the height the largest
     * value, in landscape the other way round (AppWidgetManager docs). Issue #67:
     * the earlier code read the landscape height in portrait.
     */
    fun size(c: Context, manager: AppWidgetManager, widgetId: Int): WidgetSize? {
        val o = manager.getAppWidgetOptions(widgetId)
        val minW = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        val maxW = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)
        val minH = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
        val maxH = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
        val landscape = c.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        val w = if (landscape) (if (maxW > 0) maxW else minW) else (if (minW > 0) minW else maxW)
        val h = if (landscape) (if (minH > 0) minH else maxH) else (if (maxH > 0) maxH else minH)
        return if (w <= 0 || h <= 0) null else WidgetSize(w, h)
    }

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
