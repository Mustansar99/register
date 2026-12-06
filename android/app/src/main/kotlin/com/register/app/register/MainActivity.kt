package com.register.app.register

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "register/app_icon"
        private val ALIASES = listOf(
            "AliasArchivalPaper",
            "AliasArchivalDark",
            "AliasMaroonFolio",
            "AliasMilitaryLog",
            "AliasSaddleLeather",
            "AliasBrushedSteel"
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
