package com.batterylab.power_alert.alarm

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** "STOP ALARM" button on the notification. */
class StopAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        AlarmController.stop(context)
    }
}
