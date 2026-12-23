package io.github.botrops1.surecompanion

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * What one widget shows, chosen in its settings ([WidgetSettingsActivity],
 * decision Q40): any mix of buttons and account balances, in the user's order.
 */
data class WidgetConfig(
    /** [ADD], [DRAFTS] or the id of a shortcut. */
    val buttons: List<String>,
    /** Ids of accounts. */
    val accounts: List<String>,
    /** One total of [accounts] instead of each on its own. */
    val total: Boolean,
    /** Names under the buttons. */
    val names: Boolean,
) {
    fun toJson(): String = JSONObject()
        .put("buttons", JSONArray(buttons))
        .put("accounts", JSONArray(accounts))
        .put("total", total)
        .put("names", names)
        .toString()

    companion object {
        // A shortcut id is a UUID and never starts with "@".
        const val ADD = "@add"
        const val DRAFTS = "@drafts"

        fun parse(text: String): WidgetConfig? = try {
            val o = JSONObject(text)
            WidgetConfig(
                buttons = strings(o.optJSONArray("buttons")),
                accounts = strings(o.optJSONArray("accounts")),
                total = o.optBoolean("total", false),
                names = o.optBoolean("names", true),
            )
        } catch (e: Exception) {
            null
        }

        private fun strings(array: JSONArray?): List<String> =
            if (array == null) emptyList() else (0 until array.length()).map { array.getString(it) }

        /**
         * The choice of a widget that was placed before the settings were one screen,
         * or what a new widget starts with: each kind shows what it always showed.
         */
        fun initial(c: Context, widgetId: Int, kind: WidgetKind): WidgetConfig = when (kind) {
            WidgetKind.MAIN -> WidgetConfig(
                buttons = listOf(ADD, DRAFTS) + WidgetData.shortcuts(c).take(8).map { it.id },
                accounts = emptyList(),
                total = false,
                names = WidgetData.oldNames(c, widgetId),
            )
            WidgetKind.SMALL -> WidgetConfig(
                buttons = listOf(WidgetData.oldSingle(c, widgetId) ?: ADD),
                accounts = emptyList(),
                total = false,
                names = WidgetData.oldNames(c, widgetId),
            )
            WidgetKind.BALANCE -> {
                val chosen = WidgetData.oldAccounts(c, widgetId)
                val known = WidgetData.accounts(c).map { it.id }
                WidgetConfig(
                    buttons = if (chosen.isEmpty()) listOf(ADD) else emptyList(),
                    // In the order of the app's home screen, as before.
                    accounts = known.filter { it in chosen }.ifEmpty { chosen },
                    total = WidgetData.oldTotal(c, widgetId),
                    names = true,
                )
            }
        }
    }
}

/**
 * The entries of Android's widget list. They are one and the same widget; only
 * the size when added (and the first choice in the settings) differs. [BALANCE]
 * is no longer offered: it stays for the ones that are on a home screen already.
 */
enum class WidgetKind(val widthDp: Int, val heightDp: Int) {
    MAIN(330, 104),
    SMALL(78, 104),
    BALANCE(160, 104),
}
