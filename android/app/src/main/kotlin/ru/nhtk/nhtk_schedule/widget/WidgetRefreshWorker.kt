package ru.nhtk.nhtk_schedule.widget

import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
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
 * Периодическое обновление всех 4 виджетов без участия Flutter:
 * перерисовывает обратный отсчёт/списки и планирует обновление
 * на границе следующего занятия.
 */
class WidgetRefreshWorker(
    context: Context,
    params: WorkerParameters
) : Worker(context, params) {

    override fun doWork(): Result {
        return try {
            val context = applicationContext
            refreshAllWidgets(context)
            scheduleNextBoundary()
            Result.success()
        } catch (_: Exception) {
            Result.success()
        }
    }

    private fun scheduleNextBoundary() {
        val context = applicationContext
        val snapshot = WSnapshot.load(context) ?: return
        val next = snapshot.nextBoundaryMs(System.currentTimeMillis()) ?: return
        val delay = next - System.currentTimeMillis()
        if (delay <= 0) return
        try {
            WorkManager.getInstance(context).enqueueUniqueWork(
                BOUNDARY_WORK,
                ExistingWorkPolicy.REPLACE,
                OneTimeWorkRequestBuilder<WidgetRefreshWorker>()
                    .setInitialDelay(delay, TimeUnit.MILLISECONDS)
                    .build()
            )
        } catch (_: Exception) {
            // WorkManager может быть недоступен — не критично.
        }
    }

    companion object {
        private const val PERIODIC_WORK = "nhtkWidgetRefreshPeriodic"
        private const val BOUNDARY_WORK = "nhtkWidgetRefreshBoundary"

        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            NextLessonWidgetProvider.refreshAll(context, manager)
            CurrentLessonWidgetProvider.refreshAll(context, manager)
            TodayWidgetProvider.refreshAll(context, manager)
            UpcomingWidgetProvider.refreshAll(context, manager)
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
                // WorkManager недоступен — виджеты обновятся системным таймером.
            }
        }

        /** Немедленное обновление (после синхронизации в приложении). */
        fun refreshNow(context: Context) {
            // Сначала обновляем синхронно, чтобы пользователь увидел результат мгновенно
            try {
                refreshAllWidgets(context)
            } catch (_: Exception) {
                // игнорируем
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
                // игнорируем
            }
        }
    }
}

/** Перезапуск задач после перезагрузки устройства. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            WidgetRefreshWorker.ensureScheduled(context)
            try {
                WidgetRefreshWorker.refreshAllWidgets(context)
            } catch (_: Exception) {
            }
        }
    }
}
