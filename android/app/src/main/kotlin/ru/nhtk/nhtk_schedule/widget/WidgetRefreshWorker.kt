package ru.nhtk.nhtk_schedule.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.OutOfQuotaPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.util.concurrent.TimeUnit

/**
 * Обновление всех 4 виджетов без участия Flutter:
 *  - поддерживает поминутный не-пробуждающий таймер (AlarmManager.RTC) во время пар и перемен,
 *    не расходуя батарею при выключенном экране;
 *  - планирует точное обновление на границах начала/окончания пар и перемен.
 */
class WidgetRefreshWorker(
    context: Context,
    params: WorkerParameters
) : Worker(context, params) {

    override fun doWork(): Result {
        return try {
            val context = applicationContext
            refreshAllWidgets(context)
            Result.success()
        } catch (_: Exception) {
            Result.success()
        }
    }

    companion object {
        private const val PERIODIC_WORK = "nhtkWidgetRefreshPeriodic"
        private const val BOUNDARY_WORK = "nhtkWidgetRefreshBoundary"
        const val ACTION_WIDGET_TICK = "ru.nhtk.nhtk_schedule.WIDGET_TICK"

        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            NextLessonWidgetProvider.refreshAll(context, manager)
            CurrentLessonWidgetProvider.refreshAll(context, manager)
            TodayWidgetProvider.refreshAll(context, manager)
            UpcomingWidgetProvider.refreshAll(context, manager)
            scheduleNextTick(context)
        }

        /** Планирует следующий тик для обновления минут таймера пары/перемены и смены фаз. */
        fun scheduleNextTick(context: Context) {
            val snapshot = WSnapshot.load(context) ?: return
            val now = System.currentTimeMillis()
            val status = snapshot.resolveStatus(now)
            val boundary = status.countdownTargetMs ?: return
            if (boundary <= now) return

            // Во время идущей пары, перемены или в течение 3 часов до начала — обновляем каждую минуту
            // через не-пробуждающий RTC (срабатывает только при активном экране, 0% лишнего расхода батареи).
            val nextMinuteBoundary = ((now / 60_000L) + 1L) * 60_000L + 500L
            val diffToBoundary = boundary - now
            val triggerAtMs = (if (diffToBoundary <= 3L * 3600_000L) {
                minOf(nextMinuteBoundary, boundary + 500L)
            } else {
                boundary + 500L
            }).coerceAtLeast(now + 1_500L)

            try {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                if (alarmManager != null) {
                    val intent = Intent(context, WidgetAlarmReceiver::class.java).apply {
                        action = ACTION_WIDGET_TICK
                    }
                    val pi = PendingIntent.getBroadcast(
                        context,
                        2002,
                        intent,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                    val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        alarmManager.canScheduleExactAlarms()
                    } else {
                        true
                    }
                    if (canExact) {
                        alarmManager.setExact(AlarmManager.RTC, triggerAtMs, pi)
                    } else {
                        alarmManager.setWindow(AlarmManager.RTC, triggerAtMs, 20_000L, pi)
                    }
                }
            } catch (_: Exception) {
                // Игнорируем ограничения OEM на AlarmManager — ниже резерв через WorkManager.
            }

            // Резервная задача WorkManager точно на границу смены пары/перемены
            val boundaryDelay = boundary - now
            if (boundaryDelay > 0L) {
                try {
                    WorkManager.getInstance(context).enqueueUniqueWork(
                        BOUNDARY_WORK,
                        ExistingWorkPolicy.REPLACE,
                        OneTimeWorkRequestBuilder<WidgetRefreshWorker>()
                            .setInitialDelay(boundaryDelay, TimeUnit.MILLISECONDS)
                            .build()
                    )
                } catch (_: Exception) {
                }
            }
        }

        fun ensureScheduled(context: Context) {
            try {
                WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                    PERIODIC_WORK,
                    ExistingPeriodicWorkPolicy.KEEP,
                    PeriodicWorkRequestBuilder<WidgetRefreshWorker>(15, TimeUnit.MINUTES)
                        .build()
                )
            } catch (_: Exception) {
            }
        }

        /** Немедленное обновление (после синхронизации в приложении). */
        fun refreshNow(context: Context) {
            try {
                refreshAllWidgets(context)
            } catch (_: Exception) {
            }
            try {
                WorkManager.getInstance(context).enqueueUniqueWork(
                    "nhtkWidgetRefreshNow",
                    ExistingWorkPolicy.REPLACE,
                    OneTimeWorkRequestBuilder<WidgetRefreshWorker>()
                        .setExpedited(OutOfQuotaPolicy.RUN_AS_NON_EXPEDITED_WORK_REQUEST)
                        .build()
                )
            } catch (_: Exception) {
            }
        }
    }
}

/** Приёмник поминутных тиков таймера и разблокировки экрана. */
class WidgetAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            WidgetRefreshWorker.refreshAllWidgets(context)
        } catch (_: Exception) {
        }
    }
}

/** Перезапуск задач после перезагрузки устройства или смены времени. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_DATE_CHANGED -> {
                WidgetRefreshWorker.ensureScheduled(context)
                try {
                    WidgetRefreshWorker.refreshAllWidgets(context)
                } catch (_: Exception) {
                }
            }
        }
    }
}
