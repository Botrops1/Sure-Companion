package io.github.botrops1.surecompanion

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.text.format.DateUtils
import android.view.View
import android.widget.RemoteViews

/**
 * Widget 3 of issue #30: the balance of the accounts chosen when the widget was
 * added ([PickAccountsActivity]). One account: its balance. Several: their total
 * (the picker only allows accounts of one currency).
 *
 * With the app lock on the app writes no balances, and this widget shows only
 * "Open Sure Companion" (the owner's decision for issue #30).
 */
class BalanceWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) render(context, manager, id)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        WidgetData.forget(context, appWidgetIds)
    }

    companion object {
        fun render(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_balance)
            views.setOnClickPendingIntent(R.id.balance_root, WidgetData.openAppPending(context))

            val snapshot = WidgetData.snapshot(context)
            val title: String
            val amount: String
            val caption: String
            if (snapshot == null) {
                title = context.getString(R.string.widget_balance_name)
                amount = context.getString(R.string.widget_open_app)
                caption = context.getString(R.string.widget_balance_no_data)
            } else if (WidgetData.isLocked(context)) {
                title = context.getString(R.string.widget_balance_name)
                amount = context.getString(R.string.widget_open_app)
                caption = context.getString(R.string.widget_balance_locked)
            } else {
                val chosen = WidgetData.balanceAccounts(context, widgetId)
                // In the order of the app's home screen, only accounts that are still there.
                val accounts = WidgetData.accounts(context).filter { it.id in chosen }
                val first = accounts.firstOrNull()
                val withBalance = accounts.filter { it.currency == first?.currency && it.balance != null }
                if (first == null || withBalance.isEmpty()) {
                    title = context.getString(R.string.widget_balance_name)
                    amount = "–"
                    caption = context.getString(R.string.widget_balance_gone)
                } else {
                    val total = withBalance.sumOf { it.balance ?: 0L }
                    title = if (withBalance.size == 1) {
                        first.name
                    } else {
                        context.getString(R.string.widget_balance_total, withBalance.size)
                    }
                    amount = WidgetData.formatMoney(total, first.digits, first.currency, WidgetData.locale(context))
                    val at = WidgetData.balancesAt(context)
                    caption = if (at == null) {
                        ""
                    } else {
                        val flags = if (DateUtils.isToday(at)) {
                            DateUtils.FORMAT_SHOW_TIME
                        } else {
                            DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_SHOW_TIME or DateUtils.FORMAT_ABBREV_ALL
                        }
                        context.getString(R.string.widget_balance_as_of, DateUtils.formatDateTime(context, at, flags))
                    }
                }
            }
            views.setTextViewText(R.id.balance_title, title)
            views.setTextViewText(R.id.balance_amount, amount)
            views.setTextViewText(R.id.balance_caption, caption)
            views.setViewVisibility(R.id.balance_caption, if (caption.isEmpty()) View.GONE else View.VISIBLE)
            manager.updateAppWidget(widgetId, views)
        }
    }
}
