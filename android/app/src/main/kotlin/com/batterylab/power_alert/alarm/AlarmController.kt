package com.batterylab.power_alert.alarm

import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.content.ContextCompat
import org.json.JSONObject
import java.util.UUID

/** Starts and stops the outage alarm. Safe to call from any component. */
object AlarmController {
    private const val TAG = "BatteryLabAlarm"
    private val main = Handler(Looper.getMainLooper())
    private val autoStop = Runnable { appCtx?.let { stop(it, acknowledged = false) } }
    private var appCtx: Context? = null

    private var lastKey: String? = null
    private var lastAt = 0L

    /** Set by MainActivity while the Flutter UI is alive. */
    var onTriggered: ((Map<String, Any?>) -> Unit)? = null
    var onStopped: (() -> Unit)? = null

    fun trigger(ctx: Context, title: String, message: String, source: String, isTest: Boolean) {
        val app = ctx.applicationContext
        appCtx = app
        val now = System.currentTimeMillis()

        // Ignore duplicates: GoodWe may repost/update the same notification.
        val key = "$source|$title|$message"
        if (AlarmPlayer.isRinging) return
        if (!isTest && key == lastKey && now - lastAt < 3 * 60_000) return
        lastKey = key
        lastAt = now

        val event = JSONObject()
            .put("id", UUID.randomUUID().toString())
            .put("title", if (isTest) "Test alarm" else title.ifBlank { "Grid power outage" })
            .put("message", message)
            .put("sourceApp", source)
            .put("receivedAt", now)
            .put("isTest", isTest)
        AlarmStore.addPending(app, event)
        AlarmStore.setActive(app, event)

        val s = AlarmSettings.load(app)
        AlarmPlayer.start(app, s)

        try {
            ContextCompat.startForegroundService(app, Intent(app, AlarmForegroundService::class.java))
        } catch (e: Exception) {
            // Background start not allowed on this device/state — show the notification directly.
            Log.w(TAG, "Foreground service start failed, posting notification", e)
            AlarmNotification.show(app, s)
        }

        main.removeCallbacks(autoStop)
        if (s.ringMinutes > 0) main.postDelayed(autoStop, s.ringMinutes * 60_000L)

        val map = AlarmStore.toMap(event)
        main.post { onTriggered?.invoke(map) }
    }

    fun stop(ctx: Context, acknowledged: Boolean = true) {
        val app = ctx.applicationContext
        main.removeCallbacks(autoStop)
        AlarmPlayer.stop(app)
        AlarmStore.getActive(app)?.let {
            if (acknowledged) AlarmStore.markAcknowledged(app, it.optString("id"), System.currentTimeMillis())
        }
        AlarmStore.setActive(app, null)
        app.stopService(Intent(app, AlarmForegroundService::class.java))
        AlarmNotification.cancel(app)
        main.post { onStopped?.invoke() }
    }

    /** The currently ringing event, or null. Clears stale state after a process restart. */
    fun activeEvent(ctx: Context): Map<String, Any?>? {
        val active = AlarmStore.getActive(ctx) ?: return null
        if (!AlarmPlayer.isRinging) {
            AlarmStore.setActive(ctx, null)
            return null
        }
        return AlarmStore.toMap(active)
    }
}
