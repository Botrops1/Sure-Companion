package io.github.botrops1.surecompanion

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.ArrayAdapter
import android.widget.ListView
import android.widget.Toast

/** Shown when a single-shortcut widget is added: which shortcut should it be? */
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
        val shortcuts = WidgetData.shortcuts(this)
        if (shortcuts.isEmpty()) {
            Toast.makeText(this, R.string.pick_shortcut_none, Toast.LENGTH_LONG).show()
            finish()
            return
        }
        setTitle(R.string.pick_shortcut_title)
        val list = ListView(this)
        list.adapter = ArrayAdapter(this, android.R.layout.simple_list_item_1, shortcuts.map { it.label })
        list.setOnItemClickListener { _, _, position, _ ->
            WidgetData.setSingleShortcut(this, widgetId, shortcuts[position].id)
            SingleShortcutWidget.render(this, AppWidgetManager.getInstance(this), widgetId)
            setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
            finish()
        }
        setContentView(list)
    }
}
