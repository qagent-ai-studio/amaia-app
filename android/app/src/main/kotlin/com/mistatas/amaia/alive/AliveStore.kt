package com.mistatas.amaia.alive

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.SystemClock

object AliveStore {
    const val DISCONNECT_WAIT_MS = 120_000L

    private const val FILE = "FlutterSharedPreferences"
    private const val PREFIX = "flutter."

    const val PHONE = PREFIX + "phone"
    const val FID = PREFIX + "push_registration_id"
    const val URL = PREFIX + "URL_CHECK_ALIVE"
    const val LAST_SENT_AT = PREFIX + "alive_last_sent_at"
    const val DISABLED = PREFIX + "alive_disabled"

    const val PAIRED = PREFIX + "ble_paired"
    const val MAC = PREFIX + "ble_mac"
    const val BLUETOOTH_ENABLED = PREFIX + "ble_bluetooth_enabled"
    const val CONNECTED = PREFIX + "ble_connected"
    const val CONNECTED_RECORDED_AT = PREFIX + "ble_connected_recorded_at"
    const val LAST_CONNECTED_AT = PREFIX + "ble_last_connected_at"
    const val BATTERY = PREFIX + "ble_battery"
    const val BATTERY_RECORDED_AT = PREFIX + "ble_battery_recorded_at"
    const val LAST_CLICK_AT = PREFIX + "ble_last_click_at"
    const val DISCONNECTED_SINCE = PREFIX + "ble_disconnected_since"
    const val DISCONNECT_PENDING = PREFIX + "ble_disconnect_pending"

    private val bleState = listOf(
        PAIRED, MAC, CONNECTED, CONNECTED_RECORDED_AT, LAST_CONNECTED_AT, BATTERY,
        BATTERY_RECORDED_AT, LAST_CLICK_AT, DISCONNECTED_SINCE, DISCONNECT_PENDING
    )

    fun prefs(context: Context): SharedPreferences =
        context.applicationContext.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    @Synchronized
    fun onConnected(context: Context, mac: String): Boolean {
        val prefs = prefs(context)
        if (!adopt(prefs, mac)) return false
        val now = System.currentTimeMillis()
        val since = long(prefs, DISCONNECTED_SINCE)
        prefs.edit()
            .putBoolean(CONNECTED, true)
            .putLong(CONNECTED_RECORDED_AT, now)
            .putLong(LAST_CONNECTED_AT, now)
            .remove(DISCONNECTED_SINCE)
            .remove(DISCONNECT_PENDING)
            .commit()
        cancelCheck(context)
        return since != null && now - since >= DISCONNECT_WAIT_MS
    }

    @Synchronized
    fun onDisconnected(context: Context, mac: String) {
        val prefs = prefs(context)
        if (!adopt(prefs, mac)) return
        if (prefs.contains(DISCONNECTED_SINCE)) return
        val now = System.currentTimeMillis()
        prefs.edit()
            .putBoolean(CONNECTED, false)
            .putLong(CONNECTED_RECORDED_AT, now)
            .putLong(DISCONNECTED_SINCE, now)
            .putBoolean(DISCONNECT_PENDING, true)
            .commit()
        scheduleCheck(context)
    }

    fun onBattery(context: Context, mac: String, percent: Int) {
        val prefs = prefs(context)
        if (!adopt(prefs, mac)) return
        prefs.edit()
            .putLong(BATTERY, percent.toLong())
            .putLong(BATTERY_RECORDED_AT, System.currentTimeMillis())
            .apply()
    }

    fun onClick(context: Context, mac: String) {
        val prefs = prefs(context)
        if (!adopt(prefs, mac)) return
        prefs.edit().putLong(LAST_CLICK_AT, System.currentTimeMillis()).apply()
    }

    fun onBluetooth(context: Context, enabled: Boolean) {
        prefs(context).edit().putBoolean(BLUETOOTH_ENABLED, enabled).apply()
    }

    @Synchronized
    fun clear(context: Context, mac: String) {
        val prefs = prefs(context)
        val stored = prefs.getString(MAC, null)
        if (stored != null && stored != mac) return
        val editor = prefs.edit()
        bleState.forEach { editor.remove(it) }
        editor.putBoolean(PAIRED, false).commit()
        cancelCheck(context)
    }

    fun readBle(prefs: SharedPreferences, bluetoothEnabled: Boolean?): AliveBle {
        val enabled = bluetoothEnabled ?: bool(prefs, BLUETOOTH_ENABLED)
        if (!prefs.getBoolean(PAIRED, false)) return AliveBle(paired = false, bluetoothEnabled = enabled)
        return AliveBle(
            paired = true,
            mac = prefs.getString(MAC, null),
            bluetoothEnabled = enabled,
            connected = bool(prefs, CONNECTED),
            connectedRecordedAt = long(prefs, CONNECTED_RECORDED_AT),
            lastConnectedAt = long(prefs, LAST_CONNECTED_AT),
            battery = long(prefs, BATTERY)?.toInt(),
            batteryRecordedAt = long(prefs, BATTERY_RECORDED_AT),
            lastClickAt = long(prefs, LAST_CLICK_AT)
        )
    }

    fun long(prefs: SharedPreferences, key: String): Long? =
        when (val value = prefs.all[key]) {
            is Long -> value
            is Int -> value.toLong()
            else -> null
        }

    fun bool(prefs: SharedPreferences, key: String): Boolean? =
        prefs.all[key] as? Boolean

    private fun adopt(prefs: SharedPreferences, mac: String): Boolean {
        val stored = prefs.getString(MAC, null)
        if (stored == null && !prefs.contains(PAIRED)) {
            prefs.edit().putBoolean(PAIRED, true).putString(MAC, mac).commit()
            return true
        }
        return stored == mac && prefs.getBoolean(PAIRED, false)
    }

    private fun scheduleCheck(context: Context) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        alarms.setAndAllowWhileIdle(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + DISCONNECT_WAIT_MS,
            checkIntent(context)
        )
    }

    private fun cancelCheck(context: Context) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        alarms.cancel(checkIntent(context))
    }

    private fun checkIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context.applicationContext,
        0,
        Intent(context.applicationContext, AliveAlarmReceiver::class.java),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )
}
