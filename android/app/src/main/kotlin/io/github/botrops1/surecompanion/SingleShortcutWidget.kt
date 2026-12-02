package io.github.botrops1.surecompanion

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews

/**
 * Widget 2 of issue #30: one button. Issue #57: it can be "Add transaction", the
 * drafts button, or one shortcut (with its category's colour and icon). Chosen
 * when the widget is added ([PickShortcutActivity]).
 *
 * Issue #67: it can be resized from 1x1 to 2x2. Square or tall: the picture over
 * the name, both growing with the widget. Wide (2x1): the name next to the
 * picture. The name can be switched off.
 */
class SingleShortcutWidget : AppWidgetProvider() {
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
        /** At least this many dp on the short side counts as a big (2x2) button. */
        private const val BIG_DP = 140

        fun render(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_single)
            val size = WidgetData.size(context, manager, widgetId)
            val names = WidgetData.showNames(context, widgetId)

            // Wide (about 2x1): the name next to the picture. Without a name it stays centred.
            val wide = names && size != null && size.widthDp >= 110 && size.widthDp * 10 >= size.heightDp * 14
            val image: Int
            val label: Int
            if (wide) {
                views.setViewVisibility(R.id.single_slot, View.GONE)
                views.setViewVisibility(R.id.single_wide, View.VISIBLE)
                image = R.id.single_wimg
                label = R.id.single_wlbl
                val iconDp = (size!!.heightDp - 24).coerceIn(36, 56)
                WidgetData.setSizeDp(views, image, iconDp, iconDp)
                views.setTextViewTextSize(label, TypedValue.COMPLEX_UNIT_SP, if (iconDp >= 48) 16f else 14f)
            } else {
                views.setViewVisibility(R.id.single_slot, View.VISIBLE)
                views.setViewVisibility(R.id.single_wide, View.GONE)
                image = R.id.single_img
                label = R.id.single_lbl
                val big = size != null && minOf(size.widthDp, size.heightDp) >= BIG_DP
                val iconDp = if (size == null) {
                    40
                } else {
                    val namesDp = if (!names) 0 else if (big) 44 else 30
                    minOf(size.widthDp * 55 / 100, size.heightDp - namesDp - 20).coerceIn(32, 80)
                }
                WidgetData.setSizeDp(views, image, iconDp, iconDp)
                views.setTextViewTextSize(label, TypedValue.COMPLEX_UNIT_SP, if (big) 16f else if (iconDp >= 52) 13f else 11f)
                views.setViewVisibility(label, if (names) View.VISIBLE else View.GONE)
            }
            views.setOnClickPendingIntent(android.R.id.background, pendingFor(context, widgetId))
            bind(context, views, widgetId, image, label)
            manager.updateAppWidget(widgetId, views)
        }

        private fun pendingFor(context: Context, widgetId: Int): PendingIntent {
            val chosen = WidgetData.singleShortcut(context, widgetId)
            return when {
                // Added, but not set up yet (the picker was cancelled): open the app.
                chosen == null -> WidgetData.openAppPending(context)
                chosen == WidgetData.SINGLE_ADD -> WidgetData.addPending(context)
                chosen == WidgetData.SINGLE_DRAFTS -> WidgetData.draftsPending(context)
                // A shortcut, also one that was deleted: the app explains that.
                else -> WidgetData.shortcutPending(context, chosen)
            }
        }

        private fun bind(context: Context, views: RemoteViews, widgetId: Int, image: Int, label: Int) {
            val chosen = WidgetData.singleShortcut(context, widgetId)
            val shortcut = WidgetData.shortcuts(context).firstOrNull { it.id == chosen }
            if (chosen == WidgetData.SINGLE_ADD) {
                views.setImageViewResource(image, R.drawable.ic_widget_add)
                views.setTextViewText(label, context.getString(R.string.widget_add_label))
                views.setContentDescription(image, context.getString(R.string.widget_add_description))
            } else if (chosen == WidgetData.SINGLE_DRAFTS) {
                WidgetData.bindDrafts(context, views, image, label)
            } else if (chosen == null) {
                views.setImageViewResource(image, R.drawable.ic_widget_missing)
                views.setTextViewText(label, context.getString(R.string.widget_open_app))
                views.setContentDescription(image, context.getString(R.string.widget_open_app))
            } else if (shortcut == null) {
                // The shortcut was deleted (or the app has not written its data yet).
                views.setImageViewResource(image, R.drawable.ic_widget_missing)
                views.setTextViewText(label, context.getString(R.string.widget_shortcut_missing))
                views.setContentDescription(image, context.getString(R.string.widget_shortcut_missing))
            } else {
                val tile = WidgetData.tile(context, shortcut.id)
                if (tile != null) {
                    views.setImageViewBitmap(image, tile)
                } else {
                    views.setImageViewResource(image, R.drawable.ic_widget_missing)
                }
                views.setTextViewText(label, shortcut.label)
                views.setContentDescription(image, shortcut.label)
            }
        }
    }
}
