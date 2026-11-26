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
 * - **Each**: the accounts are shown next to each other, as many as fit the
 *   widget's size (up to five side by side and two rows). A tap on one account
 *   opens a new entry with that account chosen. The accounts may differ in currency.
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
        private const val COLUMNS = 5
        private const val ROWS = 2
        private val ROW_IDS = intArrayOf(R.id.balance_row1, R.id.balance_row2)
        private val CELLS = intArrayOf(
            R.id.balance_cell1, R.id.balance_cell2, R.id.balance_cell3, R.id.balance_cell4, R.id.balance_cell5,
            R.id.balance_cell6, R.id.balance_cell7, R.id.balance_cell8, R.id.balance_cell9, R.id.balance_cell10,
        )
        private val NAMES = intArrayOf(
            R.id.balance_name1, R.id.balance_name2, R.id.balance_name3, R.id.balance_name4, R.id.balance_name5,
            R.id.balance_name6, R.id.balance_name7, R.id.balance_name8, R.id.balance_name9, R.id.balance_name10,
        )
        private val AMOUNTS = intArrayOf(
            R.id.balance_amt1, R.id.balance_amt2, R.id.balance_amt3, R.id.balance_amt4, R.id.balance_amt5,
            R.id.balance_amt6, R.id.balance_amt7, R.id.balance_amt8, R.id.balance_amt9, R.id.balance_amt10,
        )

        fun render(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_balance)
            views.setOnClickPendingIntent(R.id.balance_root, WidgetData.openAppPending(context))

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
            views.setViewVisibility(R.id.balance_total, View.VISIBLE)
            views.setViewVisibility(R.id.balance_grid, View.GONE)
            views.setTextViewText(R.id.balance_title, context.getString(R.string.widget_balance_name))
            views.setTextViewText(R.id.balance_amount, context.getString(R.string.widget_open_app))
            views.setTextViewText(R.id.balance_caption, caption)
            views.setViewVisibility(R.id.balance_caption, if (caption.isEmpty()) View.GONE else View.VISIBLE)
        }

        private fun renderTotal(context: Context, views: RemoteViews, accounts: List<WidgetAccountInfo>) {
            val first = accounts.firstOrNull()
            val withBalance = accounts.filter { it.currency == first?.currency && it.balance != null }
            if (first == null || withBalance.isEmpty()) {
                views.setViewVisibility(R.id.balance_total, View.VISIBLE)
                views.setViewVisibility(R.id.balance_grid, View.GONE)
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
            val at = WidgetData.balancesAt(context)
            val caption = if (at == null) {
                ""
            } else {
                val flags = if (DateUtils.isToday(at)) {
                    DateUtils.FORMAT_SHOW_TIME
                } else {
                    DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_SHOW_TIME or DateUtils.FORMAT_ABBREV_ALL
                }
                context.getString(R.string.widget_balance_as_of, DateUtils.formatDateTime(context, at, flags))
            }
            views.setViewVisibility(R.id.balance_total, View.VISIBLE)
            views.setViewVisibility(R.id.balance_grid, View.GONE)
            views.setTextViewText(R.id.balance_title, title)
            views.setTextViewText(R.id.balance_amount, amount)
            views.setTextViewText(R.id.balance_caption, caption)
            views.setViewVisibility(R.id.balance_caption, if (caption.isEmpty()) View.GONE else View.VISIBLE)
        }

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
            val options = manager.getAppWidgetOptions(widgetId)
            val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
            // Before Android has told the size, show the two cells by one the widget is added with.
            val columns = if (width <= 0) 2 else WidgetData.cells(width, COLUMNS)
            val rows = if (height <= 0) 1 else WidgetData.cells(height, ROWS)
            val shown = minOf(accounts.size, columns * rows)

            views.setViewVisibility(R.id.balance_total, View.GONE)
            views.setViewVisibility(R.id.balance_grid, View.VISIBLE)
            val locale = WidgetData.locale(context)
            for (row in 0 until ROWS) {
                val rowUsed = row < rows && row * columns < shown
                views.setViewVisibility(ROW_IDS[row], if (rowUsed) View.VISIBLE else View.GONE)
                for (col in 0 until COLUMNS) {
                    val cell = row * COLUMNS + col
                    val index = row * columns + col
                    if (!rowUsed || col >= columns) {
                        views.setViewVisibility(CELLS[cell], View.GONE)
                    } else if (index >= shown) {
                        // Room for another account, but there is none: keep the width.
                        views.setViewVisibility(CELLS[cell], View.INVISIBLE)
                    } else {
                        val account = accounts[index]
                        views.setViewVisibility(CELLS[cell], View.VISIBLE)
                        views.setTextViewText(NAMES[cell], account.name)
                        val amount = account.balance?.let {
                            WidgetData.formatMoney(it, account.digits, account.currency, locale)
                        } ?: "–"
                        views.setTextViewText(AMOUNTS[cell], amount)
                        views.setOnClickPendingIntent(CELLS[cell], WidgetData.accountPending(context, account.id))
                    }
                }
            }
        }
    }
}
