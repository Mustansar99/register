package com.register.app.register

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "register/app_icon"
        private const val WIDGET_CHANNEL = "register/widget"
        private val ALIASES = listOf(
            "AliasArchivalPaper",
            "AliasArchivalDark",
            "AliasMaroonFolio",
            "AliasMilitaryLog",
            "AliasSaddleLeather",
            "AliasBrushedSteel"
        )
    }

    private var pendingLaunchWindow: String? = null

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        pendingLaunchWindow = intent.getStringExtra("open_window")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingLaunchWindow = intent?.getStringExtra("open_window")
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "setIcon") {
                    val targetAlias = call.argument<String>("alias")
                    if (targetAlias == null || !ALIASES.contains(targetAlias)) {
                        result.error("INVALID_ALIAS", "Unknown icon alias: $targetAlias", null)
                        return@setMethodCallHandler
                    }
                    switchLauncherAlias(targetAlias)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL)
            .setMethodCallHandler { call, result ->
                val prefs = applicationContext.getSharedPreferences(
                    RegisterWidgetProvider.PREFS_NAME,
                    Context.MODE_PRIVATE
                )
                when (call.method) {
                    "syncWidget" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                        val editor = prefs.edit()
                        (args["card_bg"] as? Number)?.toInt()?.let { editor.putInt("card_bg", it) }
                        (args["paper_bg"] as? Number)?.toInt()?.let { editor.putInt("paper_bg", it) }
                        (args["ink_primary"] as? Number)?.toInt()?.let { editor.putInt("ink_primary", it) }
                        (args["ink_secondary"] as? Number)?.toInt()?.let { editor.putInt("ink_secondary", it) }
                        (args["accent_blue"] as? Number)?.toInt()?.let { editor.putInt("accent_blue", it) }
                        (args["income_green"] as? Number)?.toInt()?.let { editor.putInt("income_green", it) }
                        (args["expense_red"] as? Number)?.toInt()?.let { editor.putInt("expense_red", it) }
                        (args["transfer_amber"] as? Number)?.toInt()?.let { editor.putInt("transfer_amber", it) }
                        (args["border_color"] as? Number)?.toInt()?.let { editor.putInt("border_color", it) }
                        (args["currency_symbol"] as? String)?.let { editor.putString("currency_symbol", it) }
                        (args["show_decimals"] as? Boolean)?.let { editor.putBoolean("show_decimals", it) }
                        (args["today_spent"] as? Number)?.toDouble()?.let {
                            editor.putLong("today_spent_bits", it.toRawBits())
                        }
                        (args["theme_label"] as? String)?.let { editor.putString("theme_label", it) }
                        (args["theme_id"] as? String)?.let { editor.putString("theme_id", it) }
                        (args["add_label"] as? String)?.let { editor.putString("add_label", it) }
                        (args["spend_label"] as? String)?.let { editor.putString("spend_label", it) }
                        (args["today_entries_summary"] as? String)?.let {
                            editor.putString("today_entries_summary", it)
                        }
                        (args["scratch_recent_date"] as? String)?.let {
                            editor.putString("scratch_recent_date", it)
                        }
                        (args["scratch_recent_lines"] as? String)?.let {
                            editor.putString("scratch_recent_lines", it)
                        }
                        (args["top_expense_categories"] as? String)?.let {
                            editor.putString("top_expense_categories", it)
                        }
                        (args["top_income_categories"] as? String)?.let {
                            editor.putString("top_income_categories", it)
                        }
                        editor.apply()
                        RegisterWidgetProvider.updateAllWidgets(applicationContext)
                        ScratchWidgetProvider.updateAllWidgets(applicationContext)
                        result.success(null)
                    }
                    "drainPendingEntries" -> {
                        val pending = prefs.getString("pending_widget_entries", "[]") ?: "[]"
                        if (pending != "[]") {
                            prefs.edit().putString("pending_widget_entries", "[]").apply()
                        }
                        result.success(pending)
                    }
                    "consumeLaunchWindow" -> {
                        val win = pendingLaunchWindow
                        pendingLaunchWindow = null
                        result.success(win)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun switchLauncherAlias(activeAlias: String) {
        val pm = applicationContext.packageManager
        val pkg = applicationContext.packageName
        for (alias in ALIASES) {
            val component = ComponentName(pkg, "$pkg.$alias")
            val desiredState = if (alias == activeAlias) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            } else {
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            }
            if (pm.getComponentEnabledSetting(component) != desiredState) {
                pm.setComponentEnabledSetting(
                    component,
                    desiredState,
                    PackageManager.DONT_KILL_APP
                )
            }
        }
    }
}
