package com.presley.fit_book

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import java.util.Calendar

fun scheduleBackups(context: Context) {
    val backupIntent =
            Intent(context, BackupReceiver::class.java).apply { setPackage(context.packageName) }

    val pendingIntent =
            PendingIntent.getBroadcast(context, 0, backupIntent, PendingIntent.FLAG_IMMUTABLE)

    val calendar: Calendar =
            Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 2)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                if (timeInMillis < System.currentTimeMillis()) {
                    add(Calendar.DAY_OF_YEAR, 1)
                }
            }

    val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    alarmManager.setInexactRepeating(
            AlarmManager.RTC_WAKEUP,
            calendar.timeInMillis,
            AlarmManager.INTERVAL_DAY,
            pendingIntent
    )
}
