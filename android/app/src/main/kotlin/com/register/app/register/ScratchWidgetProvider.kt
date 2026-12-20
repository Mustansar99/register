package com.register.app.register

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class ScratchWidgetProvider : AppWidgetProvider() {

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
        fun updateAllWidgets(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(
                ComponentName(context, ScratchWidgetProvider::class.java)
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
            val prefs = context.getSharedPreferences(
                RegisterWidgetProvider.PREFS_NAME,
                Context.MODE_PRIVATE
            )
            val themeId = prefs.getString("theme_id", "archival_paper") ?: "archival_paper"
            val cardBg = prefs.getInt("card_bg", 0xFFFFFDF8.toInt())
            val borderColor = prefs.getInt("border_color", 0xFF1E1A16.toInt())
            val inkPrimary = prefs.getInt("ink_primary", 0xFF1E1A16.toInt())
            val inkSecondary = prefs.getInt("ink_secondary", 0xFF6F665C.toInt())
            val accentBlue = prefs.getInt("accent_blue", 0xFF284D7A.toInt())
            val scratchDate = prefs.getString("scratch_recent_date", "Tap to open") ?: "Tap to open"
            val scratchLines = prefs.getString(
                "scratch_recent_lines",
                "No notes yet — tap to open Scratch Book"
            ) ?: "No notes yet — tap to open Scratch Book"

            val bgBitmap = WidgetThemeRenderer.renderCardBackground(
                themeId = themeId,
                cardBg = cardBg,
                borderColor = borderColor,
                inkSecondary = inkSecondary
            )

            val views = RemoteViews(context.packageName, R.layout.scratch_widget_layout)
            views.setImageViewBitmap(R.id.scratch_bg_image, bgBitmap)
            views.setTextColor(R.id.scratch_eyebrow, accentBlue)
            views.setTextColor(R.id.scratch_date, inkSecondary)
            views.setTextColor(R.id.scratch_lines, inkPrimary)
            views.setTextViewText(R.id.scratch_date, scratchDate)
            views.setTextViewText(
                R.id.scratch_lines,
                if (scratchLines.isBlank()) "No notes yet — tap to open Scratch Book" else scratchLines
            )

            val openScratchIntent = Intent(context, MainActivity::class.java).apply {
                putExtra("open_window", "scratch_book")
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pending = PendingIntent.getActivity(
                context,
                201,
                openScratchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.scratch_widget_frame, pending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
