package com.youssifmedhate.masar_german

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * A phone restart clears every alarm, so the reminder books itself again when
 * the phone comes back up.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_BOOT_COMPLETED) return
        if (Reminder.enabled(context)) Reminder.apply(context)
    }
}
