package io.github.botrops1.surecompanion

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.view.ViewGroup
import android.widget.ArrayAdapter
import android.widget.CheckBox
import android.widget.LinearLayout
import android.widget.ListView

/**
 * Shown when a single-button widget is added, and by "Settings" on a long press:
 * Add, Drafts or which shortcut? Issue #67: and whether the name is shown.
 */
class PickShortcutActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)
        val widgetId = intent?.extras?.getInt(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }
        // Add and Drafts are always there; the shortcuts follow in the user's order.
        val shortcuts = WidgetData.shortcuts(this)
        val ids = listOf(WidgetData.SINGLE_ADD, WidgetData.SINGLE_DRAFTS) + shortcuts.map { it.id }
        val labels = listOf(
            getString(R.string.pick_shortcut_add),
            getString(R.string.pick_shortcut_drafts),
        ) + shortcuts.map { it.label }
        setTitle(R.string.pick_shortcut_title)
        val names = CheckBox(this)
        names.setText(R.string.widget_names_single)
        names.isChecked = WidgetData.showNames(this, widgetId)
        val pad = (16 * resources.displayMetrics.density).toInt()

        val list = ListView(this)
        list.adapter = ArrayAdapter(this, android.R.layout.simple_list_item_1, labels)
        list.setOnItemClickListener { _, _, position, _ ->
            WidgetData.setShowNames(this, widgetId, names.isChecked)
            WidgetData.setSingleShortcut(this, widgetId, ids[position])
            SingleShortcutWidget.render(this, AppWidgetManager.getInstance(this), widgetId)
            setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
            finish()
        }
        val root = LinearLayout(this)
        root.orientation = LinearLayout.VERTICAL
        val namesParams =
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)
        namesParams.setMargins(pad, pad / 2, pad, pad / 2)
        root.addView(names, namesParams)
        root.addView(list, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        setContentView(root)
    }
}
