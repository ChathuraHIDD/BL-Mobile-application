package com.batterylab.power_alert.alarm

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

/**
 * Durable storage for alarm events. Events are kept here until the Flutter side
 * uploads them to the user's cloud history, so nothing is lost if the alarm fires
 * while the app is closed or offline.
 */
object AlarmStore {
    private const val PREFS = "batterylab_alarm_state"
    private const val MAX_PENDING = 200

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    @Synchronized
    fun addPending(ctx: Context, event: JSONObject) {
        val arr = JSONArray(prefs(ctx).getString("pending", "[]"))
        arr.put(event)
        while (arr.length() > MAX_PENDING) arr.remove(0)
        prefs(ctx).edit().putString("pending", arr.toString()).apply()
    }

    /** Records when the user stopped the alarm. */
    @Synchronized
    fun markAcknowledged(ctx: Context, id: String, at: Long) {
        val arr = JSONArray(prefs(ctx).getString("pending", "[]"))
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            if (o.optString("id") == id) {
                o.put("acknowledgedAt", at)
                prefs(ctx).edit().putString("pending", arr.toString()).apply()
                return
            }
        }
        // Event already uploaded: queue an acknowledgement-only update (receivedAt = 0).
        arr.put(JSONObject().put("id", id).put("acknowledgedAt", at).put("receivedAt", 0))
        prefs(ctx).edit().putString("pending", arr.toString()).apply()
    }

    @Synchronized
    fun takePending(ctx: Context): List<Map<String, Any?>> {
        val arr = JSONArray(prefs(ctx).getString("pending", "[]"))
        prefs(ctx).edit().putString("pending", "[]").apply()
        return (0 until arr.length()).map { toMap(arr.getJSONObject(it)) }
    }

    @Synchronized
    fun setActive(ctx: Context, event: JSONObject?) {
        prefs(ctx).edit().apply {
            if (event == null) remove("active") else putString("active", event.toString())
        }.apply()
    }

    @Synchronized
    fun getActive(ctx: Context): JSONObject? =
        prefs(ctx).getString("active", null)?.let { runCatching { JSONObject(it) }.getOrNull() }

    fun toMap(o: JSONObject): Map<String, Any?> =
        o.keys().asSequence().associateWith { k -> o.get(k).takeUnless { it == JSONObject.NULL } }
}
