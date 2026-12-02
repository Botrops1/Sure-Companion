package io.github.botrops1.surecompanion

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.text.format.DateUtils
import android.view.View
import android.widget.RemoteViews

/**
 * Widget 3 of issue #30: the balance of the accounts chosen when the widget was
 * added ([PickAccountsActivity]).
 *
 * Issue #57: two ways, chosen when it is added.
 * - **Total** (what it always did): one account shows its balance, several show
 *   their total (so they must share a currency). A tap opens the app.
 * - **Each**: the accounts are shown next to each other (one row high) or one per
 *   line (two rows high, issue #67), as many as fit the widget's size. A tap on
 *   one account opens a new entry with that account chosen. The accounts may differ in currency.
 *
 * With the app lock on the app writes no balances, and this widget shows only
 * "Open Sure Companion" (the owner's decision for issue #30).
 */
class BalanceWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) render(context, manager, id)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        render(context, manager, appWidgetId)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        WidgetData.forget(context, appWidgetIds)
    }

    companion object {
        /** Accounts side by side (one row high): at most five, each at least this wide (dp). */
        private const val MIN_CELL_DP = 76
        private val CELLS = intArrayOf(
            R.id.balance_cell1, R.id.balance_cell2, R.id.balance_cell3, R.id.balance_cell4, R.id.balance_cell5,
        )
        private val NAMES = intArrayOf(
            R.id.balance_name1, R.id.balance_name2, R.id.balance_name3, R.id.balance_name4, R.id.balance_name5,
        )
        private val AMOUNTS = intArrayOf(
            R.id.balance_amt1, R.id.balance_amt2, R.id.balance_amt3, R.id.balance_amt4, R.id.balance_amt5,
        )

        /** One account per line (two rows high): at most eight lines of 26 dp under a header. */
        private const val LINE_DP = 26
        private const val LIST_HEADER_DP = 40
        private val LINES = intArrayOf(
            R.id.balance_lrow1, R.id.balance_lrow2, R.id.balance_lrow3, R.id.balance_lrow4,
            R.id.balance_lrow5, R.id.balance_lrow6, R.id.balance_lrow7, R.id.balance_lrow8,
        )
        private val LINE_NAMES = intArrayOf(
            R.id.balance_lname1, R.id.balance_lname2, R.id.balance_lname3, R.id.balance_lname4,
            R.id.balance_lname5, R.id.balance_lname6, R.id.balance_lname7, R.id.balance_lname8,
        )
        private val LINE_AMOUNTS = intArrayOf(
            R.id.balance_lamt1, R.id.balance_lamt2, R.id.balance_lamt3, R.id.balance_lamt4,
            R.id.balance_lamt5, R.id.balance_lamt6, R.id.balance_lamt7, R.id.balance_lamt8,
        )

        fun render(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_balance)
            views.setOnClickPendingIntent(android.R.id.background, WidgetData.openAppPending(context))

            val snapshot = WidgetData.snapshot(context)
            if (snapshot == null) {
                showMessage(context, views, context.getString(R.string.widget_balance_no_data))
            } else if (WidgetData.isLocked(context)) {
                showMessage(context, views, context.getString(R.string.widget_balance_locked))
            } else {
                val chosen = WidgetData.balanceAccounts(context, widgetId)
                // In the order of the app's home screen, only accounts that are still there.
                val accounts = WidgetData.accounts(context).filter { it.id in chosen }
                if (WidgetData.balanceMode(context, widgetId) == WidgetData.MODE_EACH) {
                    renderEach(context, manager, widgetId, views, accounts)
                } else {
                    renderTotal(context, views, accounts)
                }
            }
            manager.updateAppWidget(widgetId, views)
        }

        /** The one-line message in the big box: nothing to show, and why. */
        private fun showMessage(context: Context, views: RemoteViews, caption: String) {
            showOnly(views, R.id.balance_total)
            views.setTextViewText(R.id.balance_title, context.getString(R.string.widget_balance_name))
            views.setTextViewText(R.id.balance_amount, context.getString(R.string.widget_open_app))
            views.setTextViewText(R.id.balance_caption, caption)
            views.setViewVisibility(R.id.balance_caption, if (caption.isEmpty()) View.GONE else View.VISIBLE)
        }

        private fun renderTotal(context: Context, views: RemoteViews, accounts: List<WidgetAccountInfo>) {
            val first = accounts.firstOrNull()
            val withBalance = accounts.filter { it.currency == first?.currency && it.balance != null }
            if (first == null || withBalance.isEmpty()) {
                showOnly(views, R.id.balance_total)
                views.setTextViewText(R.id.balance_title, context.getString(R.string.widget_balance_name))
                views.setTextViewText(R.id.balance_amount, "–")
                views.setTextViewText(R.id.balance_caption, context.getString(R.string.widget_balance_gone))
                views.setViewVisibility(R.id.balance_caption, View.VISIBLE)
                return
            }
            val total = withBalance.sumOf { it.balance ?: 0L }
            val title = if (withBalance.size == 1) {
                first.name
            } else {
                context.getString(R.string.widget_balance_total, withBalance.size)
            }
            val amount = WidgetData.formatMoney(total, first.digits, first.currency, WidgetData.locale(context))
            val caption = asOf(context)
            showOnly(views, R.id.balance_total)
            views.setTextViewText(R.id.balance_title, title)
            views.setTextViewText(R.id.balance_amount, amount)
            views.setTextViewText(R.id.balance_caption, caption)
            views.setViewVisibility(R.id.balance_caption, if (caption.isEmpty()) View.GONE else View.VISIBLE)
        }

        /** Shows one of the three ways (total, side by side, list) and hides the other two. */
        private fun showOnly(views: RemoteViews, container: Int) {
            for (id in intArrayOf(R.id.balance_total, R.id.balance_row, R.id.balance_list)) {
                views.setViewVisibility(id, if (id == container) View.VISIBLE else View.GONE)
            }
        }

        /** "as of 12:05" (today) or with the date, or "" when the server never confirmed the balances. */
        private fun asOf(context: Context): String {
            val at = WidgetData.balancesAt(context) ?: return ""
            val flags = if (DateUtils.isToday(at)) {
                DateUtils.FORMAT_SHOW_TIME
            } else {
                DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_SHOW_TIME or DateUtils.FORMAT_ABBREV_ALL
            }
            return context.getString(R.string.widget_balance_as_of, DateUtils.formatDateTime(context, at, flags))
        }

        private fun amountText(account: WidgetAccountInfo, locale: String): String =
            account.balance?.let { WidgetData.formatMoney(it, account.digits, account.currency, locale) } ?: "–"

        /**
         * Issue #67. One row high: the accounts side by side, as many as fit (the
         * rest are not shown; there is no "more" box, the owner resizes the widget or
         * adds a second one). Two rows high: one account per line, as many lines
         * as fit. In the order of the app's home screen.
         */
        private fun renderEach(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int,
            views: RemoteViews,
            accounts: List<WidgetAccountInfo>,
        ) {
            if (accounts.isEmpty()) {
                showMessage(context, views, context.getString(R.string.widget_balance_gone))
                return
            }
            val size = WidgetData.size(context, manager, widgetId)
            val locale = WidgetData.locale(context)
            if (size != null && size.heightDp >= WidgetData.TWO_ROWS_DP) {
                showOnly(views, R.id.balance_list)
                views.setTextViewText(R.id.balance_list_at, asOf(context))
                val fit = ((size.heightDp - LIST_HEADER_DP) / LINE_DP).coerceIn(1, LINES.size)
                for (line in LINES.indices) {
                    val account = if (line < fit) accounts.getOrNull(line) else null
                    if (account == null) {
                        views.setViewVisibility(LINES[line], View.GONE)
                        continue
                    }
                    views.setViewVisibility(LINES[line], View.VISIBLE)
                    views.setTextViewText(LINE_NAMES[line], account.name)
                    views.setTextViewText(LINE_AMOUNTS[line], amountText(account, locale))
                    views.setOnClickPendingIntent(LINES[line], WidgetData.accountPending(context, account.id))
                }
                return
            }
            // Before Android has told the size: two side by side, as the widget is added.
            val columns = if (size == null) 2 else (size.widthDp / MIN_CELL_DP).coerceIn(1, CELLS.size)
            showOnly(views, R.id.balance_row)
            for (cell in CELLS.indices) {
                val account = if (cell < columns) accounts.getOrNull(cell) else null
                if (account == null) {
                    // Fewer accounts than room: the others share the width.
                    views.setViewVisibility(CELLS[cell], View.GONE)
                    continue
                }
                views.setViewVisibility(CELLS[cell], View.VISIBLE)
                views.setTextViewText(NAMES[cell], account.name)
                views.setTextViewText(AMOUNTS[cell], amountText(account, locale))
                views.setOnClickPendingIntent(CELLS[cell], WidgetData.accountPending(context, account.id))
            }
        }
    }
}
