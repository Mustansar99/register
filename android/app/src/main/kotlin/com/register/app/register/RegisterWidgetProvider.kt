package com.register.app.register

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.widget.RemoteViews
import java.text.NumberFormat
import java.util.Locale

class RegisterWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "RegisterWidgetPrefs"

        fun updateAllWidgets(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(
                ComponentName(context, RegisterWidgetProvider::class.java)
            )
            for (id in ids) {
                updateAppWidget(context, mgr, id)
            }
        }

        private fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val themeId = prefs.getString("theme_id", "archival_paper") ?: "archival_paper"
            val cardBg = prefs.getInt("card_bg", 0xFFFFFDF8.toInt())
            val borderColor = prefs.getInt("border_color", 0xFF1E1A16.toInt())
            val inkPrimary = prefs.getInt("ink_primary", 0xFF1E1A16.toInt())
            val inkSecondary = prefs.getInt("ink_secondary", 0xFF6F665C.toInt())
            val accentBlue = prefs.getInt("accent_blue", 0xFF284D7A.toInt())
            val incomeGreen = prefs.getInt("income_green", 0xFF236B43.toInt())
            val expenseRed = prefs.getInt("expense_red", 0xFF9E2B2B.toInt())
            val transferAmber = prefs.getInt("transfer_amber", 0xFFB36B16.toInt())
            val currency = prefs.getString("currency_symbol", "Rs") ?: "Rs"
            val showDecimals = prefs.getBoolean("show_decimals", false)
            val todaySpent = Double.fromBits(
                prefs.getLong("today_spent_bits", 0.0.toRawBits())
            )
            val themeLabel = prefs.getString("theme_label", "REGISTER") ?: "REGISTER"
            val addLabel = prefs.getString("add_label", "Add") ?: "Add"
            val spendLabel = prefs.getString("spend_label", "Spend") ?: "Spend"
            val details = prefs.getString("today_entries_summary", "") ?: ""

            val formattedSpent = formatAmount(currency, todaySpent, showDecimals)
            val bgBitmap = WidgetThemeRenderer.renderCardBackground(
                themeId = themeId,
                cardBg = cardBg,
                borderColor = borderColor,
                inkSecondary = inkSecondary
            )

            val views = RemoteViews(context.packageName, R.layout.register_widget_layout)
            views.setImageViewBitmap(R.id.widget_bg_image, bgBitmap)
            views.setTextColor(R.id.widget_eyebrow, inkSecondary)
            views.setTextColor(R.id.widget_spent_amount, expenseRed)
            views.setTextColor(R.id.widget_theme_badge, accentBlue)
            views.setTextColor(R.id.widget_details, inkPrimary)
            views.setTextViewText(R.id.widget_spent_amount, formattedSpent)
            views.setTextViewText(R.id.widget_theme_badge, themeLabel.uppercase(Locale.US))
            views.setTextViewText(
                R.id.widget_details,
                if (details.isBlank()) "No entries logged today" else details
            )
            views.setTextViewText(R.id.btn_add, "+ $addLabel")
            views.setTextViewText(R.id.btn_spend, "- $spendLabel")

            views.setColorStateList(
                R.id.btn_add,
                "setBackgroundTintList",
                ColorStateList.valueOf(incomeGreen)
            )
            views.setColorStateList(
                R.id.btn_spend,
                "setBackgroundTintList",
                ColorStateList.valueOf(expenseRed)
            )
            views.setColorStateList(
                R.id.btn_transfer,
                "setBackgroundTintList",
                ColorStateList.valueOf(transferAmber)
            )

            val openAppIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openAppPending = PendingIntent.getActivity(
                context,
                100,
                openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_frame, openAppPending)
            views.setOnClickPendingIntent(R.id.widget_header, openAppPending)

            views.setOnClickPendingIntent(
                R.id.btn_add,
                quickCaptureIntent(context, 101, "income")
            )
            views.setOnClickPendingIntent(
                R.id.btn_spend,
                quickCaptureIntent(context, 102, "expense")
            )
            views.setOnClickPendingIntent(
                R.id.btn_transfer,
                quickCaptureIntent(context, 103, "transfer")
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun quickCaptureIntent(
            context: Context,
            requestCode: Int,
            mode: String
        ): PendingIntent {
            val intent = Intent(context, QuickCaptureActivity::class.java).apply {
                putExtra("mode", mode)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TASK or
                    Intent.FLAG_ACTIVITY_NO_ANIMATION
            }
            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        private fun formatAmount(currency: String, value: Double, decimals: Boolean): String {
            val fmt = NumberFormat.getNumberInstance(Locale.US).apply {
                minimumFractionDigits = if (decimals) 2 else 0
                maximumFractionDigits = if (decimals) 2 else 0
            }
            return "$currency ${fmt.format(value)}"
        }
    }
}
