package io.github.botrops1.surecompanion

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.ArrayAdapter
import android.widget.ListView

/** Shown when a single-button widget is added: Add, Drafts or which shortcut? */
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
        val list = ListView(this)
        list.adapter = ArrayAdapter(this, android.R.layout.simple_list_item_1, labels)
        list.setOnItemClickListener { _, _, position, _ ->
            WidgetData.setSingleShortcut(this, widgetId, ids[position])
            SingleShortcutWidget.render(this, AppWidgetManager.getInstance(this), widgetId)
            setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
            finish()
        }
        setContentView(list)
    }
}
