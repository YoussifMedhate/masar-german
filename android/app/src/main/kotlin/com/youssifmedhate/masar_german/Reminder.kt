package com.youssifmedhate.masar_german

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.os.Build
import android.os.PowerManager
import java.util.Calendar

/**
 * The daily review reminder, as a real Android alarm: it fires whether the app
 * is open, in the background or closed, and it comes back after a reboot.
 *
 * Exact timing needs SCHEDULE_EXACT_ALARM, which the learner can refuse. When
 * it is refused the reminder still fires daily, only less precisely, and the
 * settings screen says which mode is active.
 */
object Reminder {
    const val channelId = "masar_reminder"
    const val prefsName = "masar_reminder"
    const val requestCode = 4711

    fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(prefsName, Context.MODE_PRIVATE)

    fun enabled(context: Context): Boolean = prefs(context).getBoolean("enabled", false)

    fun hour(context: Context): Int = prefs(context).getInt("hour", 20)

    fun minute(context: Context): Int = prefs(context).getInt("minute", 0)

    /** Which mode the phone is actually using: off, exact or inexact. */
    fun mode(context: Context): String {
        if (!enabled(context)) return "off"
        return if (canExact(context)) "exact" else "inexact"
    }

    fun canPost(context: Context): Boolean =
        if (Build.VERSION.SDK_INT >= 33) {
            context.checkSelfPermission("android.permission.POST_NOTIFICATIONS") ==
                PackageManager.PERMISSION_GRANTED
        } else {
            true
        }

    fun canExact(context: Context): Boolean =
        if (Build.VERSION.SDK_INT >= 31) {
            context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()
        } else {
            true
        }

    fun ignoringBattery(context: Context): Boolean =
        if (Build.VERSION.SDK_INT >= 23) {
            context.getSystemService(PowerManager::class.java)
                .isIgnoringBatteryOptimizations(context.packageName)
        } else {
            true
        }

    /// Saves a new time. If the reminder is on, the alarm moves to it at once;
    /// if it is off, the time is kept for when he turns it on. Either way the
    /// choice survives a reboot, because the boot receiver re-reads it.
    fun setTime(context: Context, hour: Int, minute: Int) {
        prefs(context).edit().putInt("hour", hour).putInt("minute", minute).apply()
        if (enabled(context)) apply(context)
    }

    fun enable(context: Context, hour: Int, minute: Int): String {
        prefs(context).edit().putBoolean("enabled", true)
            .putInt("hour", hour).putInt("minute", minute).apply()
        return apply(context)
    }

    fun disable(context: Context) {
        prefs(context).edit().putBoolean("enabled", false).apply()
        context.getSystemService(AlarmManager::class.java).cancel(alarmIntent(context))
    }

    /** Schedules the next firing with the best mode the phone allows. */
    fun apply(context: Context): String {
        val alarm = context.getSystemService(AlarmManager::class.java)
        val pending = alarmIntent(context)
        alarm.cancel(pending)
        if (!enabled(context)) return "off"
        val at = nextFiring(hour(context), minute(context))
        val exact = canExact(context)
        return try {
            if (exact && Build.VERSION.SDK_INT >= 23) {
                alarm.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
                "exact"
            } else if (exact) {
                alarm.setExact(AlarmManager.RTC_WAKEUP, at, pending)
                "exact"
            } else {
                alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
                "inexact"
            }
        } catch (error: SecurityException) {
            // The phone changed its mind about exact alarms: keep the reminder.
            alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
            "inexact"
        }
    }

    fun nextFiring(hour: Int, minute: Int): Long {
        val target = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (target.timeInMillis <= System.currentTimeMillis()) {
            target.add(Calendar.DAY_OF_YEAR, 1)
        }
        return target.timeInMillis
    }

    fun alarmIntent(context: Context): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java)
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= 23) flags = flags or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, requestCode, intent, flags)
    }

    /** Shows the reminder now and books the next day's one. */
    fun fire(context: Context) {
        show(context)
        if (enabled(context)) apply(context)
    }

    fun show(context: Context) {
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(
                channelId,
                "تذكير المراجعة",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "تذكير يومي بكلمات المراجعة في مسار ألماني"
            }
            manager.createNotificationChannel(channel)
        }
        if (!canPost(context)) return

        var openFlags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= 23) openFlags = openFlags or PendingIntent.FLAG_IMMUTABLE
        val open = Intent(context, MainActivity::class.java).apply {
            putExtra("masar_target", "daily_plan")
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_NEW_TASK
        }
        val tap = PendingIntent.getActivity(context, requestCode + 1, open, openFlags)

        val builder = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(context, channelId)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val notification = builder
            .setContentTitle("وقت مراجعة مسار ألماني")
            .setContentText("الكلمات المستحقة مستنياك. افتح خطة النهاردة.")
            .setSmallIcon(context.applicationInfo.icon)
            .setAutoCancel(true)
            .setContentIntent(tap)
            .build()
        manager.notify(requestCode, notification)
    }
}
