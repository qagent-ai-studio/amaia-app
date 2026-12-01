package com.mistatas.amaia.alive

import android.Manifest
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.core.content.pm.PackageInfoCompat
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

object AliveSender {
    const val BLE_DISCONNECTED = "ble_disconnected"
    const val BLE_CONNECTED = "ble_connected"

    private const val TIMEOUT_MS = 10_000

    fun sendAsync(context: Context, trigger: String) {
        val app = context.applicationContext
        thread(name = "alive-$trigger") { send(app, trigger) }
    }

    @Synchronized
    fun sendPendingDisconnect(context: Context): Boolean {
        val prefs = AliveStore.prefs(context)
        if (!prefs.getBoolean(AliveStore.PAIRED, false)) return false
        if (!prefs.getBoolean(AliveStore.DISCONNECT_PENDING, false)) return false
        val since = AliveStore.long(prefs, AliveStore.DISCONNECTED_SINCE) ?: return false
        if (AliveStore.bool(prefs, AliveStore.CONNECTED) != false) {
            prefs.edit().remove(AliveStore.DISCONNECT_PENDING).commit()
            return false
        }
        if (System.currentTimeMillis() - since < AliveStore.DISCONNECT_WAIT_MS) return false
        val sent = send(context, BLE_DISCONNECTED)
        if (sent) prefs.edit().remove(AliveStore.DISCONNECT_PENDING).commit()
        return sent
    }

    fun send(context: Context, trigger: String): Boolean {
        val prefs = AliveStore.prefs(context)
        val phone = prefs.getString(AliveStore.PHONE, null)?.takeIf { it.isNotEmpty() } ?: return false
        val url = prefs.getString(AliveStore.URL, null)?.trim()?.takeIf { it.isNotEmpty() } ?: return false
        val now = System.currentTimeMillis()
        return try {
            val body = AlivePayload.build(
                phone = AlivePayload.amaiaPhone(phone),
                fid = prefs.getString(AliveStore.FID, null),
                trigger = trigger,
                app = app(context),
                permissions = permissions(context),
                ble = AliveStore.readBle(prefs, bluetoothEnabled(context)),
                sentAt = now
            )
            val response = post(url, body) ?: return false
            prefs.edit().putLong(AliveStore.LAST_SENT_AT, now).commit()
            if (disabled(response)) prefs.edit().putBoolean(AliveStore.DISABLED, true).commit()
            android.util.Log.i("AliveSender", "Señal $trigger enviada")
            true
        } catch (e: Exception) {
            android.util.Log.w("AliveSender", "No se pudo enviar $trigger: ${e.message}")
            false
        }
    }

    private fun post(url: String, body: String): String? {
        val connection = URL(url).openConnection() as HttpURLConnection
        return try {
            connection.requestMethod = "POST"
            connection.connectTimeout = TIMEOUT_MS
            connection.readTimeout = TIMEOUT_MS
            connection.doOutput = true
            connection.setRequestProperty("Content-Type", "application/json; charset=utf-8")
            connection.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
            if (connection.responseCode != 200) return null
            connection.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        } finally {
            connection.disconnect()
        }
    }

    private fun disabled(response: String): Boolean = try {
        JSONObject(response).opt("status")?.toString() == "0"
    } catch (_: Exception) {
        false
    }

    private fun app(context: Context): AliveApp {
        val info = context.packageManager.getPackageInfo(context.packageName, 0)
        return AliveApp(
            platform = "android",
            osVersion = Build.VERSION.RELEASE ?: "",
            appVersion = info.versionName ?: "",
            buildNumber = PackageInfoCompat.getLongVersionCode(info).toString()
        )
    }

    private fun permissions(context: Context): AlivePermissions {
        fun granted(vararg names: String) =
            if (names.any { ContextCompat.checkSelfPermission(context, it) == PackageManager.PERMISSION_GRANTED }) {
                "granted"
            } else {
                "denied"
            }
        return AlivePermissions(
            sms = granted(Manifest.permission.SEND_SMS),
            phone = granted(Manifest.permission.CALL_PHONE),
            location = granted(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION
            ),
            locationBackground = granted(Manifest.permission.ACCESS_BACKGROUND_LOCATION),
            notifications = if (NotificationManagerCompat.from(context).areNotificationsEnabled()) {
                "granted"
            } else {
                "denied"
            },
            bluetooth = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                granted(Manifest.permission.BLUETOOTH_CONNECT)
            } else {
                "granted"
            }
        )
    }

    private fun bluetoothEnabled(context: Context): Boolean? = try {
        (context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter?.isEnabled
    } catch (_: Exception) {
        null
    }
}
