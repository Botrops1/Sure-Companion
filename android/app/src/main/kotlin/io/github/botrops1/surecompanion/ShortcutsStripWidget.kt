package io.github.botrops1.surecompanion

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews

/**
 * Widget 1 of issue #30: a strip whose width the user chooses on the home screen.
 * One cell wide it is only the "Add transaction" button; every cell more shows
 * one more shortcut (in the user's order), with its category's colour and icon.
 */
class ShortcutsStripWidget : AppWidgetProvider() {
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

    companion object {
        private val SLOTS = intArrayOf(R.id.strip_slot1, R.id.strip_slot2, R.id.strip_slot3, R.id.strip_slot4)
        private val IMAGES = intArrayOf(R.id.strip_img1, R.id.strip_img2, R.id.strip_img3, R.id.strip_img4)
        private val LABELS = intArrayOf(R.id.strip_lbl1, R.id.strip_lbl2, R.id.strip_lbl3, R.id.strip_lbl4)

        /** How many cells wide the widget is now (1 to 4). Android's usual cell is about 70 dp. */
        private fun cellsFor(minWidthDp: Int): Int = ((minWidthDp + 30) / 70).coerceIn(1, 4)

        fun render(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val minWidth = manager.getAppWidgetOptions(widgetId)
                .getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
            val cells = cellsFor(minWidth)
            val views = RemoteViews(context.packageName, R.layout.widget_strip)

            // Cell 1 is always "Add transaction".
            views.setViewVisibility(SLOTS[0], View.VISIBLE)
            views.setImageViewResource(IMAGES[0], R.drawable.ic_widget_add)
            views.setTextViewText(LABELS[0], context.getString(R.string.widget_add_label))
            views.setContentDescription(IMAGES[0], context.getString(R.string.widget_add_description))
            views.setOnClickPendingIntent(SLOTS[0], WidgetData.addPending(context))

            // The other cells: the first shortcuts, in the user's order.
            val shortcuts = WidgetData.shortcuts(context)
            for (slot in 1 until 4) {
                val shortcut = shortcuts.getOrNull(slot - 1)
                if (slot >= cells) {
                    views.setViewVisibility(SLOTS[slot], View.GONE)
                } else if (shortcut == null) {
                    // Room for a shortcut that does not exist: keep the cell empty.
                    views.setViewVisibility(SLOTS[slot], View.INVISIBLE)
                } else {
                    views.setViewVisibility(SLOTS[slot], View.VISIBLE)
                    val tile = WidgetData.tile(context, shortcut.id)
                    if (tile != null) {
                        views.setImageViewBitmap(IMAGES[slot], tile)
                    } else {
                        views.setImageViewResource(IMAGES[slot], R.drawable.ic_widget_missing)
                    }
                    views.setTextViewText(LABELS[slot], shortcut.label)
                    views.setContentDescription(IMAGES[slot], shortcut.label)
                    views.setOnClickPendingIntent(SLOTS[slot], WidgetData.shortcutPending(context, shortcut.id))
                }
            }
            manager.updateAppWidget(widgetId, views)
        }
    }
}
