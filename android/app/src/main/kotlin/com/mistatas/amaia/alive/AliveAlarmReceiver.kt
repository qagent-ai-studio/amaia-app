package com.mistatas.amaia.alive

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import kotlin.concurrent.thread

class AliveAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val pending = goAsync()
        val app = context.applicationContext
        thread(name = "alive-disconnect-check") {
            try {
                AliveSender.sendPendingDisconnect(app)
            } finally {
                pending.finish()
            }
        }
    }
}
