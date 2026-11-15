package io.github.botrops1.surecompanion

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews

/**
 * Widget 2 of issue #30: one shortcut as a 1x1 button, with its category's
 * colour and icon. Which shortcut is chosen when the widget is added
 * ([PickShortcutActivity]).
 */
class SingleShortcutWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) render(context, manager, id)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        WidgetData.forget(context, appWidgetIds)
    }

    companion object {
        fun render(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_single)
            val chosen = WidgetData.singleShortcut(context, widgetId)
            val shortcut = WidgetData.shortcuts(context).firstOrNull { it.id == chosen }
            if (chosen == null) {
                // Added, but not set up yet (the picker was cancelled): open the app.
                views.setImageViewResource(R.id.single_img, R.drawable.ic_widget_missing)
                views.setTextViewText(R.id.single_lbl, context.getString(R.string.widget_open_app))
                views.setOnClickPendingIntent(R.id.single_slot, WidgetData.openAppPending(context))
            } else if (shortcut == null) {
                // The shortcut was deleted (or the app has not written its data yet). A tap
                // opens the app, which explains it.
                views.setImageViewResource(R.id.single_img, R.drawable.ic_widget_missing)
                views.setTextViewText(R.id.single_lbl, context.getString(R.string.widget_shortcut_missing))
                views.setOnClickPendingIntent(R.id.single_slot, WidgetData.shortcutPending(context, chosen))
            } else {
                val tile = WidgetData.tile(context, shortcut.id)
                if (tile != null) {
                    views.setImageViewBitmap(R.id.single_img, tile)
                } else {
                    views.setImageViewResource(R.id.single_img, R.drawable.ic_widget_missing)
                }
                views.setTextViewText(R.id.single_lbl, shortcut.label)
                views.setContentDescription(R.id.single_img, shortcut.label)
                views.setOnClickPendingIntent(R.id.single_slot, WidgetData.shortcutPending(context, shortcut.id))
            }
            manager.updateAppWidget(widgetId, views)
        }
    }
}
