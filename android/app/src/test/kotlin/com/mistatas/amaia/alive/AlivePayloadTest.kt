package com.mistatas.amaia.alive

import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File
import java.time.OffsetDateTime
import java.util.TimeZone

class AlivePayloadTest {

    private val chile = TimeZone.getTimeZone("GMT-03:00")

    private val android = AliveApp("android", "16", "2.2.0", "9")
    private val ios = AliveApp("ios", "18.1", "2.2.0", "9")

    private val allGranted = AlivePermissions(
        "granted", "granted", "granted", "granted", "granted", "granted"
    )
    private val iosPermissions = AlivePermissions(
        "not_applicable", "not_applicable", "granted", "denied", "provisional", "granted"
    )

    private val connected = AliveBle(
        paired = true,
        mac = "AA:BB:CC:DD:EE:FF",
        bluetoothEnabled = true,
        connected = true,
        connectedRecordedAt = millis("2026-11-19T14:29:51-03:00"),
        lastConnectedAt = millis("2026-11-19T08:02:10-03:00"),
        battery = 85,
        batteryRecordedAt = millis("2026-11-19T13:10:00-03:00"),
        lastClickAt = millis("2026-11-18T19:45:03-03:00")
    )

    private val disconnected = AliveBle(
        paired = true,
        mac = "AA:BB:CC:DD:EE:FF",
        bluetoothEnabled = false,
        connected = false,
        connectedRecordedAt = millis("2026-11-19T11:05:12-03:00"),
        lastConnectedAt = millis("2026-11-18T22:40:00-03:00"),
        battery = 62,
        batteryRecordedAt = millis("2026-11-18T22:40:00-03:00"),
        lastClickAt = millis("2026-11-17T09:12:44-03:00")
    )

    @Test
    fun androidConnectedMatchesContract() {
        assertEquals(fixture("android_connected"), build("periodic", android, allGranted, connected))
    }

    @Test
    fun iosMatchesContract() {
        assertEquals(fixture("ios_connected"), build("periodic", ios, iosPermissions, connected))
    }

    @Test
    fun noButtonMatchesContract() {
        val ble = AliveBle(paired = false, mac = "AA:BB:CC:DD:EE:FF", battery = 40, bluetoothEnabled = true)
        assertEquals(fixture("no_button"), build("immediate", android, allGranted, ble))
    }

    @Test
    fun disconnectedMatchesContract() {
        assertEquals(fixture("ble_disconnected"), build(AliveSender.BLE_DISCONNECTED, android, allGranted, disconnected))
    }

    @Test
    fun utcOffsetUsesPlusZero() {
        assertEquals(
            "2026-01-05T03:04:00+00:00",
            AlivePayload.format(millis("2026-01-05T03:04:00Z"), TimeZone.getTimeZone("UTC"))
        )
    }

    @Test
    fun addsChileanPrefix() {
        assertEquals("+56987495746", AlivePayload.amaiaPhone("987495746"))
        assertEquals("+56987495746", AlivePayload.amaiaPhone("56987495746"))
        assertEquals("+56987495746", AlivePayload.amaiaPhone("+56 9 8749 5746"))
    }

    @Test
    fun escapesStrings() {
        assertEquals("\"a\\\"b\\\\c\\n\"", AlivePayload.json("a\"b\\c\n"))
    }

    private fun build(trigger: String, app: AliveApp, permissions: AlivePermissions, ble: AliveBle) =
        AlivePayload.build(
            phone = "+56912345678",
            fid = "dGhpcyBpcyBhIEZJRA",
            trigger = trigger,
            app = app,
            permissions = permissions,
            ble = ble,
            sentAt = millis("2026-11-19T14:30:00-03:00"),
            timeZone = chile
        )

    private fun millis(iso: String) = OffsetDateTime.parse(iso).toInstant().toEpochMilli()

    private fun fixture(name: String): String {
        val text = File("../../test/alive/fixtures/$name.json").readText()
        val out = StringBuilder()
        var inString = false
        var escaped = false
        for (c in text) {
            if (inString) {
                out.append(c)
                if (escaped) escaped = false
                else if (c == '\\') escaped = true
                else if (c == '"') inString = false
            } else if (c == '"') {
                inString = true
                out.append(c)
            } else if (!c.isWhitespace()) {
                out.append(c)
            }
        }
        return out.toString()
    }
}
