package io.github.botrops1.surecompanion

/** How the balances of a widget are drawn. */
enum class BalanceStyle {
    NONE,

    /** One amount, as large as the room allows. */
    BIG,

    /** Next to each other, a name over an amount. */
    SIDE,

    /** One per line: name left, amount right. */
    LIST,

    /** Under each other in a narrow widget: a name over its amount. */
    STACK,
}

/**
 * What fits in a widget of a given size, and how it is laid out (decision Q40).
 * Only numbers, no Android classes, so the rules can be read (and run) on their
 * own. The same rules serve every widget and the preview in its settings.
 *
 * - One row high: the balances left, the buttons right of them.
 * - Taller: the balances on top, the buttons in a row under them.
 * - What does not fit is left out, the last ones first. The first balance has a
 *   place before the first button, and that before a second of either.
 */
data class WidgetPlan(
    val tall: Boolean,
    val style: BalanceStyle,
    val balances: Int,
    val buttons: Int = 0,
    /** How many buttons a row holds. */
    val columns: Int = 0,
    val iconDp: Int = 0,
    /** Lines for the names under the buttons: 0 (switched off, or no room), 1 or 2. */
    val nameLines: Int = 0,
    /** One button alone in a wide widget: its name stands next to the picture. */
    val nameBeside: Boolean = false,
    /** Room for a line that says how old the balances are. */
    val showTime: Boolean = false,
) {
    val rows: Int get() = if (columns == 0) 0 else (buttons + columns - 1) / columns

    /**
     * [names]: names under the buttons are switched on. [longNames]: one of them
     * needs two lines. [fontScale]: the phone's text size (1 is normal).
     */
    private class Maker(val names: Boolean, val longNames: Boolean, val fontScale: Float) {
        /** The height of one account in a list, and in a narrow widget. */
        val line = maxOf(30, (20 * fontScale).toInt())
        val stacked = maxOf(44, (24 + 18 * fontScale).toInt())
        val time = (18 * fontScale).toInt() + 2

        /** The height of one amount with its name and how old it is. */
        val big = (36 + 33 * fontScale).toInt()

        private fun nameDp(lines: Int): Int = if (lines == 0) 0 else 4 + (15 * fontScale * lines).toInt()

        private fun nameLines(height: Int, most: Int): Int = when {
            !names -> 0
            most == 2 && longNames && height >= 40 + nameDp(2) -> 2
            height >= 30 + nameDp(1) -> 1
            else -> 0
        }

        fun balances(w: Int, h: Int, count: Int, tall: Boolean): WidgetPlan {
            val sideways = (w / BALANCE_DP).coerceIn(1, minOf(4, count))
            val style = when {
                count == 1 -> BalanceStyle.BIG
                tall && w < NARROW_DP && h >= count * stacked -> BalanceStyle.STACK
                tall && h >= 2 * line -> BalanceStyle.LIST
                sideways == 1 -> BalanceStyle.BIG
                else -> BalanceStyle.SIDE
            }
            val shown = when (style) {
                BalanceStyle.STACK -> count
                BalanceStyle.LIST -> (h / line).coerceIn(1, count)
                BalanceStyle.SIDE -> sideways
                else -> 1
            }
            val showTime = when (style) {
                BalanceStyle.STACK -> h - shown * stacked >= time
                BalanceStyle.LIST -> h - shown * line >= time
                BalanceStyle.BIG -> h >= big
                else -> false
            }
            return WidgetPlan(tall, style, shown, showTime = showTime)
        }

        fun onlyButtons(w: Int, h: Int, count: Int): WidgetPlan {
            val perRow = (w / BUTTON_DP).coerceIn(1, MAX_COLUMNS)
            val maxRows = (h / 68).coerceIn(1, 5)
            // As few rows as needed, filled evenly: six buttons are 3 + 3, not 5 + 1.
            val rows = ((count + perRow - 1) / perRow).coerceIn(1, maxRows)
            val shown = minOf(count, rows * perRow)
            val columns = maxOf(1, (shown + rows - 1) / rows)
            val beside = names && shown == 1 && w >= 100 && w * 10 >= h * 14
            return withButtons(WidgetPlan(true, BalanceStyle.NONE, 0), shown, columns, w / columns, h / rows)
                .let { if (beside) it.copy(iconDp = (h - 12).coerceIn(24, 56), nameBeside = true, nameLines = 1) else it }
        }

        fun beside(w: Int, h: Int, balances: Int, buttons: Int): WidgetPlan {
            // Hand out the width in turns: a balance, a button, a balance, …
            var left = w - BALANCE_DP
            var shown = 1
            var fit = 0
            while (true) {
                val button = fit < minOf(MAX_COLUMNS, buttons) && left >= NARROW_BUTTON_DP
                if (button) {
                    fit++
                    left -= NARROW_BUTTON_DP
                }
                val balance = shown < balances && left >= BALANCE_DP
                if (balance) {
                    shown++
                    left -= BALANCE_DP
                }
                if (!button && !balance) break
            }
            return withButtons(balances(w - fit * NARROW_BUTTON_DP, h, balances, false), fit, fit, NARROW_BUTTON_DP, h)
        }

        fun above(w: Int, h: Int, balances: Int, buttons: Int): WidgetPlan {
            val perRow = (w / BUTTON_DP).coerceIn(1, MAX_COLUMNS)
            // More rows of buttons only when every balance has its line first.
            val spare = h - (if (balances == 1) big else balances * line + time)
            val needed = (buttons + perRow - 1) / perRow
            val rows = (spare / LOW_ROW_DP).coerceIn(1, needed)
            val shown = minOf(buttons, rows * perRow)
            val columns = (shown + rows - 1) / rows
            // Higher rows for names of two lines, if that takes no balance away.
            val rowDp = if (names && longNames && rows * HIGH_ROW_DP <= spare) HIGH_ROW_DP else LOW_ROW_DP
            val top = balances(w, h - rows * rowDp, balances, true)
            val plan = withButtons(top, shown, columns, w / columns, rowDp, if (rowDp == HIGH_ROW_DP) 2 else 1)
            return plan.copy(iconDp = minOf(plan.iconDp, 44))
        }

        /** The picture of a button is as large as its place allows, 24 to 64 dp. */
        private fun withButtons(
            plan: WidgetPlan,
            buttons: Int,
            columns: Int,
            slotW: Int,
            slotH: Int,
            mostLines: Int = 2,
        ): WidgetPlan {
            val lines = nameLines(slotH, mostLines)
            val icon = minOf(slotW * 72 / 100, slotH - nameDp(lines) - 2).coerceIn(24, 64)
            return plan.copy(buttons = buttons, columns = columns, iconDp = icon, nameLines = lines)
        }
    }

    companion object {
        /** From this height (dp) a widget is two rows high. One row is about 60 to 120 dp, two from about 150. */
        const val TALL_DP = 150

        /** The space between the widget's edge and what is in it. */
        const val PAD_DP = 8

        /** Narrower than this, a name and an amount do not fit well next to each other. */
        private const val NARROW_DP = 200

        /** A button in a widget of only buttons, or in the row under the balances: at least this wide. */
        private const val BUTTON_DP = 60

        /** A button next to balances: exactly this wide (`widget_button_narrow.xml`). */
        const val NARROW_BUTTON_DP = 56

        /** A row of buttons under the balances (`widget_button_row_low.xml`, `widget_button_row_high.xml`). */
        const val LOW_ROW_DP = 76
        const val HIGH_ROW_DP = 88

        /** The smallest place for one amount with its name. */
        private const val BALANCE_DP = 88
        private const val MAX_COLUMNS = 5

        fun of(
            widthDp: Int,
            heightDp: Int,
            balances: Int,
            buttons: Int,
            names: Boolean,
            longNames: Boolean = false,
            fontScale: Float = 1f,
        ): WidgetPlan {
            val w = widthDp - 2 * PAD_DP
            val h = heightDp - 2 * PAD_DP
            val tall = heightDp >= TALL_DP
            val maker = Maker(names, longNames, fontScale)
            return when {
                balances == 0 -> maker.onlyButtons(w, h, buttons)
                buttons == 0 -> maker.balances(w, h, balances, tall)
                tall -> maker.above(w, h, balances, buttons)
                else -> maker.beside(w, h, balances, buttons)
            }
        }
    }
}
