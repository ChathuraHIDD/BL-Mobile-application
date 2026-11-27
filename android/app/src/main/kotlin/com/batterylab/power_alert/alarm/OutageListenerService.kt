package com.batterylab.power_alert.alarm

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

/**
 * Watches notifications posted on the phone. When the GoodWe SEMS app reports
 * "Fault - Grid Power Outage" (or similar), the alarm starts.
 * The user grants access in Settings › Notification access.
 */
class OutageListenerService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        try {
            if (sbn.packageName == packageName) return
            val s = AlarmSettings.load(this)
            if (!s.enabled) return
            if (s.onlyGoodWe && !OutageMatcher.isGoodWePackage(sbn.packageName)) return

            val ex = sbn.notification.extras
            val title = ex.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty()
            val parts = mutableListOf<String>()
            for (k in listOf(
                Notification.EXTRA_TEXT, Notification.EXTRA_BIG_TEXT,
                Notification.EXTRA_SUB_TEXT, Notification.EXTRA_SUMMARY_TEXT, Notification.EXTRA_INFO_TEXT,
            )) ex.getCharSequence(k)?.toString()?.let { if (it.isNotBlank()) parts += it }
            ex.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)?.forEach { parts += it.toString() }
            val text = parts.distinct().joinToString(" ").trim()

            if (!OutageMatcher.isOutage("$title $text")) return
            Log.i("BatteryLabAlarm", "Outage notification from ${sbn.packageName}: $title")
            AlarmController.trigger(this, title, text, sbn.packageName, isTest = false)
        } catch (e: Exception) {
            Log.e("BatteryLabAlarm", "Failed to process notification", e)
        }
    }
}

object OutageMatcher {
    private val goodWePackages = listOf("goodwe", "sems", "solargo")

    private val outagePhrases = listOf(
        "grid power outage", "power outage", "grid outage", "grid failure", "grid fail",
        "utility loss", "grid lost", "grid loss", "loss of grid", "mains failure", "mains lost",
        "no grid", "grid disconnected", "grid down",
    )

    /** Messages announcing that power is back must not ring the alarm. */
    private val recoveryPhrases = listOf(
        "restored", "recovered", "recovery", "resolved", "back to normal", "cleared", "reconnected",
    )

    fun isGoodWePackage(pkg: String) = pkg.lowercase().let { p -> goodWePackages.any { p.contains(it) } }

    fun isOutage(raw: String): Boolean {
        val t = raw.lowercase().replace(Regex("[^a-z0-9]+"), " ").trim()
        if (recoveryPhrases.any { t.contains(it) }) return false
        return outagePhrases.any { t.contains(it) }
    }
}
