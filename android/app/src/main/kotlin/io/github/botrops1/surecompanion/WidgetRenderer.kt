package io.github.botrops1.surecompanion

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import android.text.format.DateUtils
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews

/** Draws every widget, and the preview in the settings (decision Q40). */
object WidgetRenderer {
    /** One amount with its name; [accountId] is null for a total or a message. */
    private data class Balance(val name: String, val amount: String, val accountId: String?, val note: String? = null)

    fun update(c: Context, manager: AppWidgetManager, widgetId: Int, kind: WidgetKind) {
        val size = WidgetData.size(c, manager, widgetId) ?: WidgetSize(kind.widthDp, kind.heightDp)
        manager.updateAppWidget(widgetId, build(c, WidgetData.config(c, widgetId, kind), size))
    }

    fun build(c: Context, config: WidgetConfig, size: WidgetSize): RemoteViews {
        val balances = balances(c, config)
        val buttons = buttons(c, config)
        val plan = plan(c, config, size, balances.size, buttons)

        val views = RemoteViews(
            c.packageName,
            when {
                plan.balances == 0 -> R.layout.widget_buttons
                plan.tall -> R.layout.widget_tall
                else -> R.layout.widget_flat
            },
        )
        views.setOnClickPendingIntent(android.R.id.background, WidgetData.openAppPending(c))
        views.removeAllViews(R.id.widget_balances)
        views.removeAllViews(R.id.widget_buttons)
        views.setViewVisibility(R.id.widget_balances, if (plan.balances == 0) View.GONE else View.VISIBLE)
        views.setViewVisibility(R.id.widget_buttons, if (plan.buttons == 0) View.GONE else View.VISIBLE)

        addBalances(c, views, plan, balances.take(plan.balances), narrow = size.widthDp < 110)
        addButtons(c, views, plan, buttons.take(plan.buttons), nameRoom(c, size, plan))
        return views
    }

    private fun plan(c: Context, config: WidgetConfig, size: WidgetSize, balances: Int, buttons: List<String>): WidgetPlan {
        val fontScale = c.resources.configuration.fontScale
        val plan = WidgetPlan.of(size.widthDp, size.heightDp, balances, buttons.size, config.names, false, fontScale)
        if (plan.nameLines == 0 || plan.nameBeside) return plan
        val room = nameRoom(c, size, plan)
        val paint = namePaint(c)
        val long = buttons.take(plan.buttons).any { code ->
            val name = label(c, code).trim()
            ' ' in name && paint.measureText(name) > room
        }
        if (!long) return plan
        return WidgetPlan.of(size.widthDp, size.heightDp, balances, buttons.size, config.names, true, fontScale)
    }

    /** How many of the chosen balances and buttons have no room at [size]. */
    fun leftOut(c: Context, config: WidgetConfig, size: WidgetSize): Pair<Int, Int> {
        val balances = balances(c, config).size
        val buttons = buttons(c, config)
        val plan = plan(c, config, size, balances, buttons)
        return Pair(balances - plan.balances, buttons.size - plan.buttons)
    }

    /** The width in pixels a name has under its button. */
    private fun nameRoom(c: Context, size: WidgetSize, plan: WidgetPlan): Float {
        val slot = if (plan.tall) {
            (size.widthDp - 2 * WidgetPlan.PAD_DP) / maxOf(1, plan.columns)
        } else {
            WidgetPlan.NARROW_BUTTON_DP
        }
        return (slot - 5) * c.resources.displayMetrics.density
    }

    /** Measures names in pixels, as `widget_button.xml` writes them. */
    private fun namePaint(c: Context) = Paint().apply {
        typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, 12f, c.resources.displayMetrics)
    }

    private fun shorten(word: String, paint: Paint, room: Float): String {
        if (paint.measureText(word) <= room) return word
        var end = word.length - 1
        while (end > 1 && paint.measureText(word.substring(0, end) + "…") > room) end--
        return word.substring(0, end) + "…"
    }

    // ---- balances ------------------------------------------------------------

    private fun balances(c: Context, config: WidgetConfig): List<Balance> {
        if (config.accounts.isEmpty()) return emptyList()
        val title = c.getString(R.string.widget_balances_title)
        if (WidgetData.snapshot(c) == null) {
            return listOf(Balance(title, "–", null, c.getString(R.string.widget_balance_no_data)))
        }
        // Owner's decision for issue #30: with the app lock on, no balance.
        if (WidgetData.isLocked(c)) {
            return listOf(
                Balance(title, c.getString(R.string.widget_balance_hidden), null, c.getString(R.string.widget_balance_locked)),
            )
        }
        val known = WidgetData.accounts(c).associateBy { it.id }
        val accounts = config.accounts.mapNotNull { known[it] }
        if (accounts.isEmpty()) {
            return listOf(Balance(title, "–", null, c.getString(R.string.widget_balance_gone)))
        }
        val locale = WidgetData.locale(c)
        if (config.total) {
            val first = accounts.first()
            val same = accounts.filter { it.currency == first.currency && it.balance != null }
            val name = if (same.size == 1) first.name else c.getString(R.string.widget_balance_total, same.size)
            val amount = if (same.isEmpty()) {
                "–"
            } else {
                WidgetData.formatMoney(same.sumOf { it.balance ?: 0L }, first.digits, first.currency, locale)
            }
            return listOf(Balance(name, amount, null))
        }
        return accounts.map {
            val amount = it.balance?.let { cents -> WidgetData.formatMoney(cents, it.digits, it.currency, locale) } ?: "–"
            Balance(it.name, amount, it.id)
        }
    }

    private fun addBalances(c: Context, views: RemoteViews, plan: WidgetPlan, balances: List<Balance>, narrow: Boolean) {
        val time = if (plan.showTime) asOf(c) else ""
        for (balance in balances) {
            val layout = when (plan.style) {
                BalanceStyle.BIG -> R.layout.widget_balance_big
                BalanceStyle.SIDE -> R.layout.widget_balance_side
                BalanceStyle.STACK -> R.layout.widget_balance_stack
                else -> R.layout.widget_balance_line
            }
            val item = RemoteViews(c.packageName, layout)
            item.setTextViewText(R.id.balance_name, balance.name)
            item.setTextViewText(R.id.balance_amount, balance.amount)
            // One cell wide: every dp goes to the amount.
            if (narrow) item.setViewPadding(R.id.balance_item, 0, 0, 0, 0)
            if (plan.style == BalanceStyle.BIG) {
                val note = balance.note ?: time
                item.setTextViewText(R.id.balance_time, note)
                item.setViewVisibility(
                    R.id.balance_time,
                    if (plan.showTime && note.isNotEmpty()) View.VISIBLE else View.GONE,
                )
            }
            item.setOnClickPendingIntent(
                R.id.balance_item,
                balance.accountId?.let { WidgetData.accountPending(c, it) } ?: WidgetData.openAppPending(c),
            )
            views.addView(R.id.widget_balances, item)
        }
        if ((plan.style == BalanceStyle.LIST || plan.style == BalanceStyle.STACK) && time.isNotEmpty()) {
            val line = RemoteViews(c.packageName, R.layout.widget_balance_time)
            line.setTextViewText(R.id.balance_time, time)
            views.addView(R.id.widget_balances, line)
        }
    }

    /** "as of 12:05" (today) or "as of Dec 20", or "" when the server never confirmed the balances. */
    private fun asOf(c: Context): String {
        val at = WidgetData.balancesAt(c) ?: return ""
        val flags = if (DateUtils.isToday(at)) {
            DateUtils.FORMAT_SHOW_TIME
        } else {
            DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_NO_YEAR or DateUtils.FORMAT_ABBREV_ALL
        }
        return c.getString(R.string.widget_balance_as_of, DateUtils.formatDateTime(c, at, flags))
    }

    // ---- buttons -------------------------------------------------------------

    /**
     * The buttons that exist. A shortcut that was deleted is left out; when nothing
     * else would be left in the widget, it stays as a warning that opens the app.
     */
    private fun buttons(c: Context, config: WidgetConfig): List<String> {
        val known = WidgetData.shortcuts(c).map { it.id }
        val there = config.buttons.filter { it.startsWith("@") || it in known }
        return if (there.isEmpty() && config.accounts.isEmpty()) config.buttons.take(1) else there
    }

    private fun addButtons(c: Context, views: RemoteViews, plan: WidgetPlan, buttons: List<String>, room: Float) {
        if (buttons.isEmpty()) return
        if (!plan.tall) {
            val layout = if (plan.nameLines == 2) R.layout.widget_button_narrow_two else R.layout.widget_button_narrow
            for (code in buttons) views.addView(R.id.widget_buttons, button(c, layout, code, plan, room))
            return
        }
        val rowLayout = when {
            plan.balances == 0 -> R.layout.widget_button_row
            plan.nameLines == 2 -> R.layout.widget_button_row_high
            else -> R.layout.widget_button_row_low
        }
        val layout = when {
            plan.nameBeside -> R.layout.widget_button_wide
            plan.nameLines == 2 -> R.layout.widget_button_two
            else -> R.layout.widget_button
        }
        for (chunk in buttons.chunked(plan.columns)) {
            val row = RemoteViews(c.packageName, rowLayout)
            row.removeAllViews(R.id.widget_row)
            for (code in chunk) row.addView(R.id.widget_row, button(c, layout, code, plan, room))
            // A last row that is not full keeps its buttons under the ones above.
            repeat(plan.columns - chunk.size) {
                row.addView(R.id.widget_row, RemoteViews(c.packageName, R.layout.widget_button_empty))
            }
            views.addView(R.id.widget_buttons, row)
        }
    }

    private fun label(c: Context, code: String): String = when (code) {
        WidgetConfig.ADD -> c.getString(R.string.widget_add_label)
        WidgetConfig.DRAFTS -> c.getString(R.string.widget_drafts_label)
        else -> WidgetData.shortcuts(c).firstOrNull { it.id == code }?.label
            ?: c.getString(R.string.widget_shortcut_missing)
    }

    private fun button(c: Context, layout: Int, code: String, plan: WidgetPlan, room: Float): RemoteViews {
        val item = RemoteViews(c.packageName, layout)
        val spoken: String
        val tap: PendingIntent
        item.setViewVisibility(R.id.button_badge, View.GONE)
        when (code) {
            WidgetConfig.ADD -> {
                spoken = c.getString(R.string.widget_add_description)
                tap = WidgetData.addPending(c)
                item.setImageViewResource(R.id.button_picture, R.drawable.ic_widget_add)
            }
            WidgetConfig.DRAFTS -> {
                // Grey with none waiting, green with their number otherwise (issue #57).
                val count = WidgetData.draftCount(c)
                spoken = c.getString(R.string.widget_drafts_description, count)
                tap = WidgetData.draftsPending(c)
                item.setImageViewResource(
                    R.id.button_picture,
                    if (count > 0) R.drawable.ic_widget_drafts_waiting else R.drawable.ic_widget_drafts,
                )
                if (count > 0) {
                    item.setViewVisibility(R.id.button_badge, View.VISIBLE)
                    item.setTextViewText(R.id.button_badge, if (count > 99) "99+" else count.toString())
                }
            }
            else -> {
                val shortcut = WidgetData.shortcuts(c).firstOrNull { it.id == code }
                val tile = if (shortcut == null) null else WidgetData.tile(c, code, plan.iconDp)
                spoken = shortcut?.label ?: c.getString(R.string.widget_shortcut_missing_description)
                // Also for one that was deleted: the app explains that.
                tap = WidgetData.shortcutPending(c, code)
                if (tile != null) {
                    item.setImageViewBitmap(R.id.button_picture, tile)
                } else {
                    item.setImageViewResource(R.id.button_picture, R.drawable.ic_widget_warning)
                }
            }
        }
        setSquareDp(item, R.id.button_picture, plan.iconDp)
        val label = label(c, code)
        item.setTextViewText(
            R.id.button_name,
            // On two lines each word is shortened by itself, so none is broken in the middle.
            if (plan.nameLines < 2) {
                label
            } else {
                val paint = namePaint(c)
                label.split(' ').joinToString(" ") { shorten(it, paint, room) }
            },
        )
        item.setViewVisibility(R.id.button_name, if (plan.nameLines > 0) View.VISIBLE else View.GONE)
        if (plan.nameBeside) {
            item.setTextViewTextSize(R.id.button_name, TypedValue.COMPLEX_UNIT_SP, if (plan.iconDp >= 48) 16f else 14f)
        }
        item.setContentDescription(R.id.button_item, spoken)
        item.setOnClickPendingIntent(R.id.button_item, tap)
        return item
    }

    /** Only Android 12 and newer can size a view in a widget; older phones keep the layout's 40 dp. */
    private fun setSquareDp(views: RemoteViews, viewId: Int, dp: Int) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setViewLayoutWidth(viewId, dp.toFloat(), TypedValue.COMPLEX_UNIT_DIP)
            views.setViewLayoutHeight(viewId, dp.toFloat(), TypedValue.COMPLEX_UNIT_DIP)
        }
    }
}
