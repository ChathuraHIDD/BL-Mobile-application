package com.batterylab.power_alert.alarm

import android.content.Context

/** Alarm preferences pushed from the Flutter settings screen. */
data class AlarmSettings(
    val enabled: Boolean,
    val sound: String,
    val volume: Double,
    val ringMinutes: Int,
    val vibrate: Boolean,
    val onlyGoodWe: Boolean,
    val title: String,
    val body: String,
) {
    companion object {
        private const val PREFS = "batterylab_alarm_settings"

        fun load(ctx: Context): AlarmSettings {
            val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            return AlarmSettings(
                enabled = p.getBoolean("enabled", true),
                sound = p.getString("sound", "alarm_siren") ?: "alarm_siren",
                volume = p.getFloat("volume", 1f).toDouble(),
                ringMinutes = p.getInt("ringMinutes", 0),
                vibrate = p.getBoolean("vibrate", true),
                onlyGoodWe = p.getBoolean("onlyGoodWe", true),
                title = p.getString("title", null) ?: "Grid Power Outage Detected",
                body = p.getString("body", null)
                    ?: "Switch off all non-essential appliances now to preserve battery power.",
            )
        }

        fun save(ctx: Context, m: Map<*, *>) {
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().apply {
                (m["enabled"] as? Boolean)?.let { putBoolean("enabled", it) }
                (m["sound"] as? String)?.let { putString("sound", it) }
                (m["volume"] as? Number)?.let { putFloat("volume", it.toFloat()) }
                (m["ringMinutes"] as? Number)?.let { putInt("ringMinutes", it.toInt()) }
                (m["vibrate"] as? Boolean)?.let { putBoolean("vibrate", it) }
                (m["onlyGoodWe"] as? Boolean)?.let { putBoolean("onlyGoodWe", it) }
                (m["title"] as? String)?.let { putString("title", it) }
                (m["body"] as? String)?.let { putString("body", it) }
            }.apply()
        }
    }
}
