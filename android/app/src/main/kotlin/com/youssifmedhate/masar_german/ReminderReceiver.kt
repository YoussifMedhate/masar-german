package com.youssifmedhate.masar_german

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Fires at the reminder time and books tomorrow's one. */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        Reminder.fire(context)
    }
}
