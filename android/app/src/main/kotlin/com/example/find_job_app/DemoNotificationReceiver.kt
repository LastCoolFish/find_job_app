package com.example.find_job_app

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock

class DemoNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION || !canNotify(context)) return
        show(context)
        if (canSchedule(context)) schedule(context)
    }

    companion object {
        private const val ACTION = "com.example.find_job_app.DEMO_NOTIFICATION"
        private const val CHANNEL_ID = "findjob_demo"
        private const val INTERVAL_MILLIS = 5 * 60 * 1000L
        private const val LAST_MESSAGE_KEY = "last_message"
        private val messages = listOf(
            "По запросу Python найдено 12 новых вакансий",
            "В подборке Junior появилось 7 новых вакансий",
            "Нашли 5 удалённых вакансий для Flutter-разработчиков",
            "Появилось 9 новых заказов по веб-разработке",
            "По запросу «Аналитик данных» появились 4 вакансии",
            "В подборку для дизайнеров добавили 6 новых вакансий",
            "На Kwork появилось 8 заказов по запросу «Логотип»",
            "По запросу DevOps найдено 3 вакансии с указанной зарплатой",
            "На Хабр Карьере появились 2 новые стажировки",
            "В подборке для тестировщиков 10 новых вакансий",
        )

        fun canSchedule(context: Context): Boolean =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

        fun canNotify(context: Context): Boolean {
            val manager = context.getSystemService(NotificationManager::class.java)
            return manager.areNotificationsEnabled() &&
                (Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                    manager.getNotificationChannel(CHANNEL_ID)?.importance !=
                    NotificationManager.IMPORTANCE_NONE)
        }

        fun isScheduled(context: Context): Boolean =
            canSchedule(context) && alarmIntent(context, PendingIntent.FLAG_NO_CREATE) != null

        fun schedule(context: Context) {
            val alarm = checkNotNull(alarmIntent(context, PendingIntent.FLAG_UPDATE_CURRENT))
            context.getSystemService(AlarmManager::class.java).setExactAndAllowWhileIdle(
                AlarmManager.ELAPSED_REALTIME_WAKEUP,
                SystemClock.elapsedRealtime() + INTERVAL_MILLIS,
                alarm,
            )
        }

        fun cancel(context: Context) {
            val alarm = alarmIntent(context, PendingIntent.FLAG_NO_CREATE) ?: return
            context.getSystemService(AlarmManager::class.java).cancel(alarm)
            alarm.cancel()
        }

        private fun alarmIntent(context: Context, flags: Int): PendingIntent? =
            PendingIntent.getBroadcast(
                context,
                0,
                Intent(context, DemoNotificationReceiver::class.java).setAction(ACTION),
                flags or PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_ONE_SHOT,
            )

        fun show(context: Context) {
            val preferences = context.getSharedPreferences(CHANNEL_ID, Context.MODE_PRIVATE)
            val previous = preferences.getInt(LAST_MESSAGE_KEY, -1)
            val index = messages.indices.filter { it != previous }.random()
            val message = messages[index]
            val manager = context.getSystemService(NotificationManager::class.java)
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                manager.createNotificationChannel(
                    NotificationChannel(CHANNEL_ID, "Демо FindJob", NotificationManager.IMPORTANCE_HIGH),
                )
                Notification.Builder(context, CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(context)
                    .setPriority(Notification.PRIORITY_HIGH)
                    .setDefaults(Notification.DEFAULT_SOUND)
            }
            val openApp = PendingIntent.getActivity(
                context,
                0,
                Intent(context, MainActivity::class.java)
                    .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
                PendingIntent.FLAG_IMMUTABLE,
            )
            manager.notify(
                100,
                builder.setSmallIcon(R.drawable.ic_demo_notification)
                    .setContentTitle("FindJob · Демо")
                    .setContentText(message)
                    .setStyle(Notification.BigTextStyle().bigText(message))
                    .setContentIntent(openApp)
                    .setAutoCancel(true)
                    .build(),
            )
            preferences.edit().putInt(LAST_MESSAGE_KEY, index).apply()
        }
    }
}
