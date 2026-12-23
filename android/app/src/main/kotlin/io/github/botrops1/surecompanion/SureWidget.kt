package io.github.botrops1.surecompanion

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle

/**
 * A home-screen widget of the app (issue #30, one look since decision Q40).
 * What it shows is a [WidgetConfig], what fits is a [WidgetPlan], and
 * [WidgetRenderer] draws it.
 */
abstract class SureWidget(private val kind: WidgetKind) : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, appWidgetIds: IntArray) {
        for (id in appWidgetIds) WidgetRenderer.update(context, manager, id, kind)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        WidgetRenderer.update(context, manager, appWidgetId, kind)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        WidgetData.forget(context, appWidgetIds)
    }
}

// The three class names are those of the widgets before Q40. Android finds a
// placed widget by its class name, so they must stay.

/** "Sure Companion": added 4 cells wide. */
class ShortcutsStripWidget : SureWidget(WidgetKind.MAIN)

/** "Sure Companion, small": added as one cell. */
class SingleShortcutWidget : SureWidget(WidgetKind.SMALL)

/** The balance widget of before Q40, not offered any more on Android 9 and newer. */
class BalanceWidget : SureWidget(WidgetKind.BALANCE)
