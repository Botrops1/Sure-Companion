package io.github.botrops1.surecompanion

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews

/**
 * Widget 1 of issue #30, rebuilt in issues #57 and #67: "Add", the drafts button
 * (grey with no drafts, green with their number otherwise), then the shortcuts in
 * the user's order, with their category's colour and icon.
 *
 * Issue #67: the widget can be one or two rows high. As many buttons as fit at a
 * comfortable width are shown in a row (at most five), and a second row when the
 * widget is made taller. The pictures grow with the room they have. The names
 * under the pictures can be switched off ([StripSettingsActivity]).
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

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        WidgetData.forget(context, appWidgetIds)
    }

    companion object {
        private val ROWS = intArrayOf(R.id.strip_row1, R.id.strip_row2)
        private val SLOTS = intArrayOf(
            R.id.strip_slot1, R.id.strip_slot2, R.id.strip_slot3, R.id.strip_slot4, R.id.strip_slot5,
            R.id.strip_slot6, R.id.strip_slot7, R.id.strip_slot8, R.id.strip_slot9, R.id.strip_slot10,
        )
        private val IMAGES = intArrayOf(
            R.id.strip_img1, R.id.strip_img2, R.id.strip_img3, R.id.strip_img4, R.id.strip_img5,
            R.id.strip_img6, R.id.strip_img7, R.id.strip_img8, R.id.strip_img9, R.id.strip_img10,
        )
        private val LABELS = intArrayOf(
            R.id.strip_lbl1, R.id.strip_lbl2, R.id.strip_lbl3, R.id.strip_lbl4, R.id.strip_lbl5,
            R.id.strip_lbl6, R.id.strip_lbl7, R.id.strip_lbl8, R.id.strip_lbl9, R.id.strip_lbl10,
        )
        private const val PER_ROW_MAX = 5

        /** A button narrower than this (dp) is too small to tap and read comfortably. */
        private const val MIN_SLOT_DP = 64

        /** Room the names take under a picture (two lines), and the gaps around it. */
        private const val NAMES_DP = 30
        private const val GAPS_DP = 12

        /** What a button does: Add, Drafts, or a shortcut (by id). */
        private sealed class Button {
            object Add : Button()
            object Drafts : Button()
            data class Shortcut(val info: WidgetShortcutInfo) : Button()
        }

        fun render(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.widget_strip)
            val size = WidgetData.size(context, manager, widgetId)
            val names = WidgetData.showNames(context, widgetId)

            // Before Android has told the size: one row of four, as the widget is added.
            val perRow = if (size == null) 4 else (size.widthDp / MIN_SLOT_DP).coerceIn(1, PER_ROW_MAX)
            val rows = if (size != null && size.heightDp >= WidgetData.TWO_ROWS_DP) 2 else 1

            // The picture: as big as the button's room allows, between 28 and 60 dp.
            val iconDp = if (size == null) {
                40
            } else {
                val slotW = size.widthDp / perRow
                val slotH = size.heightDp / rows
                val room = minOf(slotW * 62 / 100, slotH - GAPS_DP - (if (names) NAMES_DP else 0))
                room.coerceIn(28, 60)
            }
            val textSp = if (iconDp >= 48) 12f else 11f

            val buttons = ArrayList<Button>()
            buttons.add(Button.Add)
            buttons.add(Button.Drafts)
            WidgetData.shortcuts(context).forEach { buttons.add(Button.Shortcut(it)) }

            for (row in ROWS.indices) {
                views.setViewVisibility(ROWS[row], if (row < rows) View.VISIBLE else View.GONE)
            }
            for (slot in SLOTS.indices) {
                val row = slot / PER_ROW_MAX
                val col = slot % PER_ROW_MAX
                if (row >= rows || col >= perRow) {
                    views.setViewVisibility(SLOTS[slot], View.GONE)
                    continue
                }
                val button = buttons.getOrNull(row * perRow + col)
                if (button == null) {
                    // Room for a shortcut that does not exist: keep the place empty.
                    views.setViewVisibility(SLOTS[slot], View.INVISIBLE)
                    continue
                }
                views.setViewVisibility(SLOTS[slot], View.VISIBLE)
                WidgetData.setSizeDp(views, IMAGES[slot], iconDp, iconDp)
                views.setViewVisibility(LABELS[slot], if (names) View.VISIBLE else View.GONE)
                views.setTextViewTextSize(LABELS[slot], TypedValue.COMPLEX_UNIT_SP, textSp)
                bind(context, views, button, slot)
            }
            manager.updateAppWidget(widgetId, views)
        }

        private fun bind(context: Context, views: RemoteViews, button: Button, slot: Int) {
            when (button) {
                is Button.Add -> {
                    views.setImageViewResource(IMAGES[slot], R.drawable.ic_widget_add)
                    views.setTextViewText(LABELS[slot], context.getString(R.string.widget_add_label))
                    views.setContentDescription(IMAGES[slot], context.getString(R.string.widget_add_description))
                    views.setOnClickPendingIntent(SLOTS[slot], WidgetData.addPending(context))
                }
                is Button.Drafts -> {
                    WidgetData.bindDrafts(context, views, IMAGES[slot], LABELS[slot])
                    views.setOnClickPendingIntent(SLOTS[slot], WidgetData.draftsPending(context))
                }
                is Button.Shortcut -> {
                    val shortcut = button.info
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
        }
    }
}
