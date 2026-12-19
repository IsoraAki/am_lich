package com.isora.am_lich

import android.app.ActivityManager
import android.appwidget.AppWidgetManager
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onResume() {
        super.onResume()
        LunarWidgetProvider.refreshAll(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "am_lich/widget")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getWidgetPowerStatus" -> {
                        val power = getSystemService(PowerManager::class.java)
                        val batteryOptimized = if (isXiaomi) {
                            // Android's Doze status does not report Xiaomi's per-app setting.
                            null
                        } else {
                            !power.isIgnoringBatteryOptimizations(packageName)
                        }
                        val widgets = AppWidgetManager.getInstance(this).getAppWidgetIds(
                            ComponentName(this, LunarWidgetProvider::class.java)
                        )
                        val backgroundRestricted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            getSystemService(ActivityManager::class.java).isBackgroundRestricted
                        } else {
                            null
                        }
                        result.success(mapOf(
                            "batteryOptimized" to batteryOptimized,
                            "hasWidget" to widgets.isNotEmpty(),
                            "manufacturer" to Build.MANUFACTURER.lowercase(),
                            "backgroundRestricted" to backgroundRestricted
                        ))
                    }
                    "openBatteryOptimizationSettings" -> result.success(
                        openXiaomiBatterySettings() ||
                            openSettings(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)) ||
                            openSettings(appDetailsIntent())
                    )
                    "openAppBackgroundSettings" -> result.success(
                        openXiaomiBatterySettings() ||
                            openSettings(appDetailsIntent())
                    )
                    "requestPin" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val manager = AppWidgetManager.getInstance(this)
                            val requested = try {
                                manager.isRequestPinAppWidgetSupported && manager.requestPinAppWidget(
                                    ComponentName(this, LunarWidgetProvider::class.java), null, null
                                )
                            } catch (_: IllegalStateException) {
                                false
                            }
                            result.success(requested)
                        } else {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private val isXiaomi: Boolean
        get() = Build.MANUFACTURER.equals("Xiaomi", ignoreCase = true)

    private fun openXiaomiBatterySettings(): Boolean {
        if (!isXiaomi) return false
        return openSettings(Intent().apply {
            setClassName(
                "com.miui.securitycenter",
                "com.miui.powercenter.legacypowerrank.PowerDetailActivity"
            )
            data = Uri.fromParts("package", packageName, null)
        })
    }

    private fun appDetailsIntent() = Intent(
        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        Uri.fromParts("package", packageName, null)
    )

    private fun openSettings(intent: Intent): Boolean = try {
        startActivity(intent)
        true
    } catch (_: ActivityNotFoundException) {
        false
    } catch (_: SecurityException) {
        false
    }
}
