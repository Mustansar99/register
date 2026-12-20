package com.register.app.register

import android.app.Activity
import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.text.InputType
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast
import org.json.JSONArray
import org.json.JSONObject

/**
 * Fast translucent popup overlay launched directly from the home-screen widget
 * without starting the full Flutter engine.
 */
class QuickCaptureActivity : Activity() {

    private var mode: String = "expense" // income | expense | transfer
    private var selectedAccount: String = "cash"
    private var toAccount: String = "savings"
    private lateinit var amountInput: EditText

    private var cardBg: Int = 0xFFFFFDF8.toInt()
    private var paperBg: Int = 0xFFF7F2E8.toInt()
    private var inkPrimary: Int = 0xFF1E1A16.toInt()
    private var inkSecondary: Int = 0xFF6F665C.toInt()
    private var accentBlue: Int = 0xFF284D7A.toInt()
    private var incomeGreen: Int = 0xFF236B43.toInt()
    private var expenseRed: Int = 0xFF9E2B2B.toInt()
    private var transferAmber: Int = 0xFFB36B16.toInt()
    private var borderColor: Int = 0xFF1E1A16.toInt()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        mode = intent.getStringExtra("mode") ?: "expense"

        val prefs = getSharedPreferences(RegisterWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
        cardBg = prefs.getInt("card_bg", cardBg)
        paperBg = prefs.getInt("paper_bg", paperBg)
        inkPrimary = prefs.getInt("ink_primary", inkPrimary)
        inkSecondary = prefs.getInt("ink_secondary", inkSecondary)
        accentBlue = prefs.getInt("accent_blue", accentBlue)
        incomeGreen = prefs.getInt("income_green", incomeGreen)
        expenseRed = prefs.getInt("expense_red", expenseRed)
        transferAmber = prefs.getInt("transfer_amber", transferAmber)
        borderColor = prefs.getInt("border_color", borderColor)
        val currency = prefs.getString("currency_symbol", "Rs") ?: "Rs"

        window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_VISIBLE)

        val backdrop = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            setBackgroundColor(0x88000000.toInt())
            setPadding(dp(18), dp(36), dp(18), dp(18))
            setOnClickListener { finish() }
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(18), dp(18), dp(18))
            background = roundedBox(cardBg, borderColor, dp(2), dp(20))
            isClickable = true
            isFocusable = true
        }

        val modeColor = when (mode) {
            "income" -> incomeGreen
            "transfer" -> transferAmber
            else -> expenseRed
        }
        val modeTitle = when (mode) {
            "income" -> "+ Quick Addition"
            "transfer" -> "⇄ Quick Transfer"
            else -> "- Quick Spending"
        }

        // Header
        val header = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val titleView = TextView(this).apply {
            text = modeTitle
            setTextColor(modeColor)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            setTypeface(null, Typeface.BOLD)
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        val closeBtn = TextView(this).apply {
            text = "✕"
            setTextColor(inkSecondary)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f)
            setPadding(dp(8), dp(4), dp(8), dp(4))
            setOnClickListener { finish() }
        }
        header.addView(titleView)
        header.addView(closeBtn)
        card.addView(header)

        // Amount Input
        amountInput = EditText(this).apply {
            hint = "$currency 0"
            setHintTextColor(inkSecondary)
            setTextColor(modeColor)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 26f)
            setTypeface(null, Typeface.BOLD)
            inputType = InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
            setPadding(dp(14), dp(12), dp(14), dp(12))
            background = roundedBox(paperBg, borderColor, dp(1), dp(12))
            val lp = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
            lp.topMargin = dp(12)
            layoutParams = lp
        }
        card.addView(amountInput)
        amountInput.requestFocus()

        // Account Selector
        val accountRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            val lp = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
            lp.topMargin = dp(10)
            layoutParams = lp
        }
        val accounts = listOf("cash" to "Cash", "card" to "Card", "savings" to "Savings")
        val accountButtons = mutableListOf<Pair<String, TextView>>()
        for ((id, label) in accounts) {
            val pill = TextView(this).apply {
                text = label
                gravity = Gravity.CENTER
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
                setTypeface(null, Typeface.BOLD)
                setPadding(dp(8), dp(8), dp(8), dp(8))
                val lp = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
                lp.marginEnd = dp(6)
                layoutParams = lp
            }
            accountButtons.add(id to pill)
            accountRow.addView(pill)
        }

        fun refreshAccountPills() {
            for ((id, pill) in accountButtons) {
                val active = id == selectedAccount
                pill.background = roundedBox(
                    if (active) accentBlue else paperBg,
                    if (active) accentBlue else borderColor,
                    dp(1),
                    dp(10)
                )
                pill.setTextColor(if (active) Color.WHITE else inkPrimary)
            }
        }
        for ((id, pill) in accountButtons) {
            pill.setOnClickListener {
                selectedAccount = id
                if (mode == "transfer" && toAccount == selectedAccount) {
                    toAccount = if (selectedAccount == "cash") "savings" else "cash"
                }
                refreshAccountPills()
            }
        }
        refreshAccountPills()
        card.addView(accountRow)

        if (mode == "transfer") {
            val toLabel = TextView(this).apply {
                text = "To Account"
                setTextColor(inkSecondary)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f)
                setTypeface(null, Typeface.BOLD)
                val lp = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                )
                lp.topMargin = dp(10)
                layoutParams = lp
            }
            card.addView(toLabel)

            val toRow = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                val lp = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                )
                lp.topMargin = dp(6)
                layoutParams = lp
            }
            val toButtons = mutableListOf<Pair<String, TextView>>()
            for ((id, label) in accounts) {
                val pill = TextView(this).apply {
                    text = label
                    gravity = Gravity.CENTER
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
                    setTypeface(null, Typeface.BOLD)
                    setPadding(dp(8), dp(8), dp(8), dp(8))
                    val lp = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
                    lp.marginEnd = dp(6)
                    layoutParams = lp
                }
                toButtons.add(id to pill)
                toRow.addView(pill)
            }
            fun refreshToPills() {
                for ((id, pill) in toButtons) {
                    val active = id == toAccount
                    pill.background = roundedBox(
                        if (active) transferAmber else paperBg,
                        if (active) transferAmber else borderColor,
                        dp(1),
                        dp(10)
                    )
                    pill.setTextColor(if (active) Color.WHITE else inkPrimary)
                }
            }
            for ((id, pill) in toButtons) {
                pill.setOnClickListener {
                    if (id == selectedAccount) {
                        Toast.makeText(this, "Choose a different destination", Toast.LENGTH_SHORT).show()
                        return@setOnClickListener
                    }
                    toAccount = id
                    refreshToPills()
                }
            }
            refreshToPills()
            card.addView(toRow)

            val saveBtn = Button(this).apply {
                text = "Save Transfer"
                isAllCaps = false
                setTextColor(Color.WHITE)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                setTypeface(null, Typeface.BOLD)
                background = roundedBox(transferAmber, transferAmber, 0, dp(12))
                val lp = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    dp(44)
                )
                lp.topMargin = dp(14)
                layoutParams = lp
                setOnClickListener {
                    saveEntry(
                        categoryId = "transfer",
                        categoryName = "${cap(selectedAccount)} → ${cap(toAccount)}",
                        iconCodePoint = 0xe619
                    )
                }
            }
            card.addView(saveBtn)
        } else {
            // Prominent "Select Later" button ABOVE the category grid so numpad never covers it
            val selectLaterBtn = Button(this).apply {
                text = "Select Later (Save to Today)"
                isAllCaps = false
                setTextColor(Color.WHITE)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                setTypeface(null, Typeface.BOLD)
                background = roundedBox(accentBlue, accentBlue, 0, dp(12))
                val lp = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    dp(44)
                )
                lp.topMargin = dp(12)
                layoutParams = lp
                setOnClickListener {
                    saveEntry("uncategorized", "Select Category", 0xe53c)
                }
            }
            card.addView(selectLaterBtn)

            val catLabel = TextView(this).apply {
                text = "Most-Used Categories (1-Tap Save)"
                setTextColor(inkSecondary)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f)
                setTypeface(null, Typeface.BOLD)
                val lp = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                )
                lp.topMargin = dp(10)
                layoutParams = lp
            }
            card.addView(catLabel)

            val catJson = prefs.getString(
                if (mode == "income") "top_income_categories" else "top_expense_categories",
                "[]"
            ) ?: "[]"
            val cats = parseCategories(catJson)

            val scroll = ScrollView(this).apply {
                val lp = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                )
                lp.topMargin = dp(8)
                layoutParams = lp
            }
            val grid = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
            var row: LinearLayout? = null
            cats.forEachIndexed { idx, cat ->
                if (idx % 2 == 0) {
                    row = LinearLayout(this).apply {
                        orientation = LinearLayout.HORIZONTAL
                        val lp = LinearLayout.LayoutParams(
                            ViewGroup.LayoutParams.MATCH_PARENT,
                            ViewGroup.LayoutParams.WRAP_CONTENT
                        )
                        lp.bottomMargin = dp(6)
                        layoutParams = lp
                    }
                    grid.addView(row)
                }
                val btn = Button(this).apply {
                    text = cat.name
                    isAllCaps = false
                    setTextColor(inkPrimary)
                    setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
                    setTypeface(null, Typeface.BOLD)
                    background = roundedBox(paperBg, borderColor, dp(1), dp(10))
                    val lp = LinearLayout.LayoutParams(0, dp(40), 1f)
                    if (idx % 2 == 0) lp.marginEnd = dp(6)
                    layoutParams = lp
                    setOnClickListener {
                        saveEntry(cat.id, cat.name, cat.iconCodePoint)
                    }
                }
                row?.addView(btn)
            }
            scroll.addView(grid)
            card.addView(scroll)
        }

        backdrop.addView(card)
        setContentView(backdrop)
    }

    private fun saveEntry(categoryId: String, categoryName: String, iconCodePoint: Int) {
        val raw = amountInput.text.toString().trim().toDoubleOrNull() ?: 0.0
        if (raw <= 0.0) {
            Toast.makeText(this, "Enter an amount greater than 0", Toast.LENGTH_SHORT).show()
            return
        }

        val prefs = getSharedPreferences(RegisterWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
        val existingJson = prefs.getString("pending_widget_entries", "[]") ?: "[]"
        val arr = JSONArray(existingJson)

        val obj = JSONObject().apply {
            put("type", mode)
            put("amount", raw)
            put("account", selectedAccount)
            if (mode == "transfer") put("to_account", toAccount)
            put("category_id", categoryId)
            put("category_name", categoryName)
            put("icon_code_point", iconCodePoint)
            put("note", "Quick widget entry")
            put("timestamp", System.currentTimeMillis())
        }
        arr.put(obj)

        val editor = prefs.edit()
        editor.putString("pending_widget_entries", arr.toString())

        if (mode == "expense") {
            val curSpent = Double.fromBits(prefs.getLong("today_spent_bits", 0.0.toRawBits()))
            editor.putLong("today_spent_bits", (curSpent + raw).toRawBits())
        }
        val currency = prefs.getString("currency_symbol", "Rs") ?: "Rs"
        val sign = when (mode) {
            "income" -> "+"
            "transfer" -> "⇄"
            else -> "-"
        }
        val amtStr = if (raw == raw.toLong().toDouble()) raw.toLong().toString() else raw.toString()
        val newLine = "$categoryName · $sign $currency $amtStr"
        val prevSummary = prefs.getString("today_entries_summary", "") ?: ""
        val lines = (listOf(newLine) + prevSummary.lines().filter { it.isNotBlank() }).take(3)
        editor.putString("today_entries_summary", lines.joinToString("\n"))
        editor.apply()

        RegisterWidgetProvider.updateAllWidgets(this)
        Toast.makeText(this, "Saved!", Toast.LENGTH_SHORT).show()
        finish()
    }

    private fun cap(s: String): String = s.replaceFirstChar { it.uppercase() }

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    private fun roundedBox(fill: Int, stroke: Int, strokeWidth: Int, radius: Int): GradientDrawable {
        return GradientDrawable().apply {
            setColor(fill)
            cornerRadius = radius.toFloat()
            if (strokeWidth > 0) setStroke(strokeWidth, stroke)
        }
    }

    private data class QuickCat(val id: String, val name: String, val iconCodePoint: Int)

    private fun parseCategories(json: String): List<QuickCat> {
        val out = mutableListOf<QuickCat>()
        try {
            val arr = JSONArray(json)
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                out.add(
                    QuickCat(
                        id = o.getString("id"),
                        name = o.getString("name"),
                        iconCodePoint = o.optInt("icon", 0xe53c)
                    )
                )
            }
        } catch (_: Exception) {
        }
        if (out.isEmpty()) {
            if (mode == "income") {
                out.add(QuickCat("salary", "Salary", 0xe8f9))
                out.add(QuickCat("freelance", "Freelance", 0xe30a))
            } else {
                out.add(QuickCat("food", "Food", 0xe56c))
                out.add(QuickCat("transport", "Transport", 0xe531))
                out.add(QuickCat("groceries", "Groceries", 0xe8cc))
                out.add(QuickCat("bills", "Bills", 0xe8b0))
            }
        }
        return out
    }
}
