package com.batterylab.power_alert.alarm

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import androidx.core.app.NotificationCompat
import com.batterylab.power_alert.MainActivity
import com.batterylab.power_alert.R

/** The high-priority, full-screen alarm notification. */
object AlarmNotification {
    const val CHANNEL_ID = "grid_outage_alarm"
    const val NOTIFICATION_ID = 4401
    const val ACTION_SHOW_ALARM = "com.batterylab.action.SHOW_ALARM"

    fun ensureChannel(ctx: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = ctx.getSystemService(NotificationManager::class.java)
        if (nm.getNotificationChannel(CHANNEL_ID) != null) return
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "Grid outage alarm", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "Loud alarm when GoodWe reports a grid power outage"
                setSound(null, null) // the alarm sound is played by AlarmPlayer on the alarm stream
                enableVibration(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setBypassDnd(true)
                enableLights(true)
                lightColor = Color.RED
            },
        )
    }

    fun build(ctx: Context, s: AlarmSettings): Notification {
        ensureChannel(ctx)
        val open = Intent(ctx, MainActivity::class.java).apply {
            action = ACTION_SHOW_ALARM
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val openPi = PendingIntent.getActivity(
            ctx, 1, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stopPi = PendingIntent.getBroadcast(
            ctx, 2, Intent(ctx, StopAlarmReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(ctx, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_alarm)
            .setColor(0xFFF58A1F.toInt())
            .setContentTitle("⚠ ${s.title}")
            .setContentText("Switch off non-essential appliances now to save battery.")
            .setStyle(NotificationCompat.BigTextStyle().bigText(s.body))
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(openPi)
            .setFullScreenIntent(openPi, true)
            .addAction(R.drawable.ic_stat_alarm, "STOP ALARM", stopPi)
            .build()
    }

    fun show(ctx: Context, s: AlarmSettings) {
        runCatching {
            ctx.getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, build(ctx, s))
        }
    }

    fun cancel(ctx: Context) {
        ctx.getSystemService(NotificationManager::class.java).cancel(NOTIFICATION_ID)
    }
}
