package com.mistatas.amaia.alive

import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

data class AliveApp(
    val platform: String,
    val osVersion: String,
    val appVersion: String,
    val buildNumber: String
)

data class AlivePermissions(
    val sms: String,
    val phone: String,
    val location: String,
    val locationBackground: String,
    val notifications: String,
    val bluetooth: String
)

data class AliveBle(
    val paired: Boolean,
    val mac: String? = null,
    val bluetoothEnabled: Boolean? = null,
    val connected: Boolean? = null,
    val connectedRecordedAt: Long? = null,
    val lastConnectedAt: Long? = null,
    val battery: Int? = null,
    val batteryRecordedAt: Long? = null,
    val lastClickAt: Long? = null
)

object AlivePayload {

    fun build(
        phone: String,
        fid: String?,
        trigger: String,
        app: AliveApp,
        permissions: AlivePermissions,
        ble: AliveBle,
        sentAt: Long,
        timeZone: TimeZone = TimeZone.getDefault()
    ): String {
        val sent = format(sentAt, timeZone)
        val paired = ble.paired
        fun time(value: Long?) = if (paired && value != null) format(value, timeZone) else null
        val body = linkedMapOf<String, Any?>(
            "schema_version" to 1,
            "phone" to phone,
            "fid" to fid?.takeIf { it.isNotEmpty() },
            "battery_device" to (if (paired) ble.battery ?: 0 else 0),
            "sent_at" to sent,
            "trigger" to trigger,
            "app" to linkedMapOf(
                "platform" to app.platform,
                "os_version" to app.osVersion,
                "app_version" to app.appVersion,
                "build_number" to app.buildNumber
            ),
            "permissions" to linkedMapOf(
                "recorded_at" to sent,
                "sms" to permissions.sms,
                "phone" to permissions.phone,
                "location" to permissions.location,
                "location_background" to permissions.locationBackground,
                "notifications" to permissions.notifications,
                "bluetooth" to permissions.bluetooth
            ),
            "ble" to linkedMapOf(
                "paired" to paired,
                "mac" to (if (paired) ble.mac else null),
                "bluetooth_enabled" to ble.bluetoothEnabled,
                "connected" to (if (paired) ble.connected else null),
                "connected_recorded_at" to time(ble.connectedRecordedAt),
                "last_connected_at" to time(ble.lastConnectedAt),
                "battery" to (if (paired) ble.battery else null),
                "battery_recorded_at" to time(ble.batteryRecordedAt),
                "last_click_at" to time(ble.lastClickAt)
            )
        )
        return json(body)
    }

    fun amaiaPhone(phone: String): String {
        val trimmed = phone.trim()
        val digits = trimmed.filter { it.isDigit() }
        return when {
            trimmed.startsWith("+") -> "+$digits"
            digits.length == 11 && digits.startsWith("56") -> "+$digits"
            else -> "+56$digits"
        }
    }

    fun format(millis: Long, timeZone: TimeZone): String {
        val formatter = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US)
        formatter.timeZone = timeZone
        val offsetMinutes = timeZone.getOffset(millis) / 60_000
        val sign = if (offsetMinutes < 0) "-" else "+"
        val absolute = kotlin.math.abs(offsetMinutes)
        return formatter.format(Date(millis)) +
            sign + "%02d:%02d".format(Locale.US, absolute / 60, absolute % 60)
    }

    fun json(value: Any?): String = when (value) {
        null -> "null"
        is String -> quote(value)
        is Boolean, is Int, is Long -> value.toString()
        is Map<*, *> -> value.entries.joinToString(",", "{", "}") {
            quote(it.key.toString()) + ":" + json(it.value)
        }
        else -> quote(value.toString())
    }

    private fun quote(text: String): String {
        val out = StringBuilder("\"")
        for (c in text) {
            when {
                c == '"' -> out.append("\\\"")
                c == '\\' -> out.append("\\\\")
                c == '\n' -> out.append("\\n")
                c == '\r' -> out.append("\\r")
                c == '\t' -> out.append("\\t")
                c < ' ' -> out.append("\\u%04x".format(Locale.US, c.code))
                else -> out.append(c)
            }
        }
        return out.append('"').toString()
    }
}
