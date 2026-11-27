package com.batterylab.power_alert

import android.Manifest
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.view.WindowManager
import androidx.core.app.NotificationManagerCompat
import com.batterylab.power_alert.alarm.AlarmController
import com.batterylab.power_alert.alarm.AlarmNotification
import com.batterylab.power_alert.alarm.AlarmSettings
import com.batterylab.power_alert.alarm.AlarmStore
import com.batterylab.power_alert.alarm.OutageListenerService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private val listenerComponent by lazy { ComponentName(this, OutageListenerService::class.java) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        AlarmNotification.ensureChannel(this)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.batterylab/alarm").also {
            it.setMethodCallHandler(::onCall)
        }
        AlarmController.onTriggered = { event ->
            showOverLockScreen(true)
            channel?.invokeMethod("onAlarm", event)
        }
        AlarmController.onStopped = {
            showOverLockScreen(false)
            channel?.invokeMethod("onAlarmStopped", null)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        AlarmController.onTriggered = null
        AlarmController.onStopped = null
        channel?.setMethodCallHandler(null)
        channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        if (intent?.action == AlarmNotification.ACTION_SHOW_ALARM) showOverLockScreen(true)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == AlarmNotification.ACTION_SHOW_ALARM) {
            showOverLockScreen(true)
            AlarmController.activeEvent(this)?.let { channel?.invokeMethod("onAlarm", it) }
        }
    }

    override fun onResume() {
        super.onResume()
        // Ask Android to reconnect the listener in case it was killed by the OEM.
        if (hasNotificationAccess()) {
            runCatching { NotificationListenerService.requestRebind(listenerComponent) }
        }
    }

    /** Lets the alarm screen appear above the lock screen and turn the display on. */
    private fun showOverLockScreen(on: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(on)
            setTurnScreenOn(on)
        } else {
            @Suppress("DEPRECATION")
            val f = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (on) window.addFlags(f) else window.clearFlags(f)
        }
        if (on) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private fun hasNotificationAccess() =
        NotificationManagerCompat.getEnabledListenerPackages(this).contains(packageName)

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "updateSettings" -> {
                AlarmSettings.save(this, call.arguments as Map<*, *>)
                result.success(null)
            }
            "getReadiness" -> result.success(readiness())
            "openNotificationAccess" -> {
                openNotificationAccess(); result.success(null)
            }
            "requestNotifications" -> {
                requestNotifications(); result.success(null)
            }
            "openFullScreenSettings" -> {
                if (Build.VERSION.SDK_INT >= 34) {
                    tryStart(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:$packageName")))
                }
                result.success(null)
            }
            "requestBatteryUnrestricted" -> {
                @Suppress("BatteryLife")
                val ok = tryStart(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName")))
                if (!ok) tryStart(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                result.success(null)
            }
            "testAlarm" -> {
                val delay = (call.argument<Number>("delayMs") ?: 0).toLong()
                val app = applicationContext
                Handler(Looper.getMainLooper()).postDelayed({
                    AlarmController.trigger(
                        app, "Test alarm", "This is a test of your BatteryLab outage alarm.", "test", isTest = true,
                    )
                }, delay)
                result.success(null)
            }
            "stopAlarm" -> {
                AlarmController.stop(this); result.success(null)
            }
            "getActiveAlarm" -> result.success(AlarmController.activeEvent(this))
            "takePendingEvents" -> result.success(AlarmStore.takePending(this))
            else -> result.notImplemented()
        }
    }

    private fun readiness(): Map<String, Boolean> {
        val nm = getSystemService(NotificationManager::class.java)
        val pm = getSystemService(PowerManager::class.java)
        return mapOf(
            "notificationAccess" to hasNotificationAccess(),
            "notificationsAllowed" to NotificationManagerCompat.from(this).areNotificationsEnabled(),
            "fullScreenAllowed" to (Build.VERSION.SDK_INT < 34 || nm.canUseFullScreenIntent()),
            "batteryUnrestricted" to pm.isIgnoringBatteryOptimizations(packageName),
        )
    }

    private fun openNotificationAccess() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val detail = Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS)
                .putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME, listenerComponent.flattenToString())
            if (tryStart(detail)) return
        }
        tryStart(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
    }

    private fun requestNotifications() {
        if (NotificationManagerCompat.from(this).areNotificationsEnabled()) return
        val prefs = getSharedPreferences("batterylab_ui", Context.MODE_PRIVATE)
        val askedBefore = prefs.getBoolean("askedPostNotifications", false)
        if (Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED &&
            (!askedBefore || shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS))
        ) {
            prefs.edit().putBoolean("askedPostNotifications", true).apply()
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7001)
            return
        }
        tryStart(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
    }

    private fun tryStart(i: Intent): Boolean = try {
        startActivity(i); true
    } catch (_: Exception) {
        false
    }

}
