package io.github.botrops1.surecompanion

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.widget.ArrayAdapter
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ListView
import android.widget.RadioButton
import android.widget.RadioGroup
import android.widget.Toast

/**
 * Shown when a balance widget is added: which accounts should it show, and how
 * (issue #57)? "Each account next to the others" takes any accounts. "One total"
 * adds them up, so all chosen accounts must have the same currency (one account
 * shows its balance).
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

        // How the accounts are shown. Total is what the widget always did.
        val each = RadioButton(this)
        each.id = View.generateViewId()
        each.setText(R.string.pick_accounts_mode_each)
        val total = RadioButton(this)
        total.id = View.generateViewId()
        total.setText(R.string.pick_accounts_mode_total)
        val modes = RadioGroup(this)
        modes.orientation = RadioGroup.VERTICAL
        modes.addView(each)
        modes.addView(total)
        modes.check(if (WidgetData.balanceMode(this, widgetId) == WidgetData.MODE_EACH) each.id else total.id)
        val totalMode = { modes.checkedRadioButtonId == total.id }

        /** A chosen account whose currency differs from [position]'s, or null. */
        fun mismatch(position: Int): Int? =
            accounts.indices.firstOrNull {
                it != position && list.isItemChecked(it) && accounts[it].currency != accounts[position].currency
            }

        val add = Button(this)
        add.setText(R.string.pick_accounts_done)
        add.isEnabled = list.checkedItemCount > 0
        val cancel = Button(this)
        cancel.setText(R.string.pick_accounts_cancel)

        list.setOnItemClickListener { _, _, position, _ ->
            if (list.isItemChecked(position) && totalMode()) {
                val other = mismatch(position)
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
        // Switching to "one total" with accounts of two currencies chosen: say so, stay on "each".
        modes.setOnCheckedChangeListener { _, checkedId ->
            if (checkedId == total.id) {
                val chosen = accounts.indices.filter { list.isItemChecked(it) }
                val firstCurrency = chosen.firstOrNull()?.let { accounts[it].currency }
                val other = chosen.firstOrNull { accounts[it].currency != firstCurrency }
                if (other != null) {
                    modes.check(each.id)
                    Toast.makeText(
                        this,
                        getString(R.string.pick_accounts_same_currency, accounts[other].currency),
                        Toast.LENGTH_LONG,
                    ).show()
                }
            }
        }
        add.setOnClickListener {
            val ids = accounts.indices.filter { list.isItemChecked(it) }.map { accounts[it].id }
            if (ids.isEmpty()) return@setOnClickListener
            WidgetData.setBalanceAccounts(this, widgetId, ids)
            WidgetData.setBalanceMode(
                this,
                widgetId,
                if (totalMode()) WidgetData.MODE_TOTAL else WidgetData.MODE_EACH,
            )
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
        root.addView(
            modes,
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT),
        )
        root.addView(list, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        root.addView(
            buttons,
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT),
        )
        setContentView(root)
    }
}
