package io.github.botrops1.surecompanion

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.view.ViewGroup
import android.widget.ArrayAdapter
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ListView
import android.widget.Toast

/**
 * Shown when a balance widget is added: which accounts should it show? One
 * account shows its balance, several show their total, so all chosen accounts
 * must have the same currency.
 */
class PickAccountsActivity : Activity() {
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
        val accounts = WidgetData.accounts(this)
        if (accounts.isEmpty()) {
            Toast.makeText(this, R.string.pick_accounts_none, Toast.LENGTH_LONG).show()
            finish()
            return
        }
        setTitle(R.string.pick_accounts_title)

        val list = ListView(this)
        list.choiceMode = ListView.CHOICE_MODE_MULTIPLE
        list.adapter = ArrayAdapter(
            this,
            android.R.layout.simple_list_item_multiple_choice,
            accounts.map { it.name + " (" + it.currency + ")" },
        )
        // Keep an earlier choice when the widget is set up again.
        val before = WidgetData.balanceAccounts(this, widgetId)
        accounts.forEachIndexed { index, account ->
            if (account.id in before) list.setItemChecked(index, true)
        }

        val add = Button(this)
        add.setText(R.string.pick_accounts_done)
        add.isEnabled = list.checkedItemCount > 0
        val cancel = Button(this)
        cancel.setText(R.string.pick_accounts_cancel)

        list.setOnItemClickListener { _, _, position, _ ->
            if (list.isItemChecked(position)) {
                val others = accounts.indices.filter { it != position && list.isItemChecked(it) }
                val other = others.firstOrNull { accounts[it].currency != accounts[position].currency }
                if (other != null) {
                    list.setItemChecked(position, false)
                    Toast.makeText(
                        this,
                        getString(R.string.pick_accounts_same_currency, accounts[other].currency),
                        Toast.LENGTH_LONG,
                    ).show()
                }
            }
            add.isEnabled = list.checkedItemCount > 0
        }
        add.setOnClickListener {
            val ids = accounts.indices.filter { list.isItemChecked(it) }.map { accounts[it].id }
            if (ids.isEmpty()) return@setOnClickListener
            WidgetData.setBalanceAccounts(this, widgetId, ids)
            BalanceWidget.render(this, AppWidgetManager.getInstance(this), widgetId)
            setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
            finish()
        }
        cancel.setOnClickListener { finish() }

        val buttons = LinearLayout(this)
        buttons.orientation = LinearLayout.HORIZONTAL
        val half = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        buttons.addView(cancel, half)
        buttons.addView(add, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))

        val root = LinearLayout(this)
        root.orientation = LinearLayout.VERTICAL
        root.addView(list, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        root.addView(
            buttons,
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT),
        )
        setContentView(root)
    }
}
