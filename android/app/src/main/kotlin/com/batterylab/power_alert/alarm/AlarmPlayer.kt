package com.batterylab.power_alert.alarm

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.PowerManager
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import com.batterylab.power_alert.R
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Plays the looping alarm on the ALARM audio stream (audible in silent / vibrate
 * mode and normally allowed through Do Not Disturb), sets the alarm volume to the
 * user's chosen level, vibrates, and holds a wake lock while ringing.
 */
object AlarmPlayer {
    private const val TAG = "BatteryLabAlarm"
    private var player: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var focusRequest: AudioFocusRequest? = null
    private var savedVolume = -1
    private var ringing = false

    val isRinging: Boolean get() = ringing

    private val alarmAttrs: AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    private fun soundRes(id: String): Int = when (id) {
        "alarm_emergency" -> R.raw.alarm_emergency
        "alarm_beacon" -> R.raw.alarm_beacon
        "alarm_klaxon" -> R.raw.alarm_klaxon
        else -> R.raw.alarm_siren
    }

    @Synchronized
    fun start(ctx: Context, s: AlarmSettings) {
        stop(ctx)
        val app = ctx.applicationContext
        val am = app.getSystemService(AudioManager::class.java)

        try {
            savedVolume = am.getStreamVolume(AudioManager.STREAM_ALARM)
            val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            am.setStreamVolume(AudioManager.STREAM_ALARM, max(1, (maxVol * s.volume).roundToInt()), 0)
        } catch (e: Exception) {
            Log.w(TAG, "Could not set alarm volume", e)
            savedVolume = -1
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(alarmAttrs).build().also { am.requestAudioFocus(it) }
        }

        try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(alarmAttrs)
            app.resources.openRawResourceFd(soundRes(s.sound)).use { afd ->
                mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            }
            mp.isLooping = true
            mp.prepare()
            mp.start()
            player = mp
        } catch (e: Exception) {
            Log.e(TAG, "Alarm playback failed", e)
        }

        if (s.vibrate) {
            val v = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                app.getSystemService(VibratorManager::class.java).defaultVibrator
            } else {
                @Suppress("DEPRECATION") app.getSystemService(Vibrator::class.java)
            }
            val pattern = longArrayOf(0, 900, 500)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                v.vibrate(
                    VibrationEffect.createWaveform(pattern, 0),
                    VibrationAttributes.createForUsage(VibrationAttributes.USAGE_ALARM),
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                @Suppress("DEPRECATION") v.vibrate(VibrationEffect.createWaveform(pattern, 0), alarmAttrs)
            } else {
                @Suppress("DEPRECATION") v.vibrate(pattern, 0)
            }
            vibrator = v
        }

        wakeLock = app.getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "BatteryLab:alarm")
            .apply { acquire(60 * 60 * 1000L) }
        ringing = true
    }

    @Synchronized
    fun stop(ctx: Context) {
        val app = ctx.applicationContext
        player?.let { runCatching { if (it.isPlaying) it.stop() }; it.release() }
        player = null
        ringing = false
        vibrator?.cancel()
        vibrator = null
        val am = app.getSystemService(AudioManager::class.java)
        if (savedVolume >= 0) {
            runCatching { am.setStreamVolume(AudioManager.STREAM_ALARM, savedVolume, 0) }
            savedVolume = -1
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focusRequest?.let { am.abandonAudioFocusRequest(it) }
            focusRequest = null
        }
        wakeLock?.let { if (it.isHeld) it.release() }
        wakeLock = null
    }
}
