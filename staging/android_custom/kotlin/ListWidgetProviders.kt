package ru.nhtk.nhtk_schedule.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.widget.RemoteViews
import ru.nhtk.nhtk_schedule.R

/**
 * Провайдеры четырёх виджетов с адаптацией под разную ширину и высоту:
 *  - NextLessonWidgetProvider    «Следующая пара»
 *  - CurrentLessonWidgetProvider «Текущая пара»
 *  - TodayWidgetProvider         «Расписание на сегодня»
 *  - UpcomingWidgetProvider      «Ближайшие занятия»
 */
class NextLessonWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateOne(context, appWidgetManager, id)
        }
        WidgetRefreshWorker.ensureScheduled(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        updateOne(context, appWidgetManager, appWidgetId)
    }

    override fun onEnabled(context: Context) {
        WidgetRefreshWorker.ensureScheduled(context)
    }

    companion object {
        fun updateOne(context: Context, manager: AppWidgetManager, appWidgetId: Int) {
            val metrics = WidgetMetrics.from(context, manager, appWidgetId)
            val views = WidgetViews.buildNextLesson(context, metrics)
            manager.updateAppWidget(appWidgetId, views)
        }

        fun refreshAll(context: Context, manager: AppWidgetManager) {
            val ids = manager.getAppWidgetIds(
                ComponentName(context, NextLessonWidgetProvider::class.java)
            )
            for (id in ids) {
                updateOne(context, manager, id)
            }
        }
    }
}

class CurrentLessonWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateOne(context, appWidgetManager, id)
        }
        WidgetRefreshWorker.ensureScheduled(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        updateOne(context, appWidgetManager, appWidgetId)
    }

    override fun onEnabled(context: Context) {
        WidgetRefreshWorker.ensureScheduled(context)
    }

    companion object {
        fun updateOne(context: Context, manager: AppWidgetManager, appWidgetId: Int) {
            val metrics = WidgetMetrics.from(context, manager, appWidgetId)
            val views = WidgetViews.buildCurrentLesson(context, metrics)
            manager.updateAppWidget(appWidgetId, views)
        }

        fun refreshAll(context: Context, manager: AppWidgetManager) {
            val ids = manager.getAppWidgetIds(
                ComponentName(context, CurrentLessonWidgetProvider::class.java)
            )
            for (id in ids) {
                updateOne(context, manager, id)
            }
        }
    }
}

/** Базовый провайдер для списковых виджетов. */
abstract class ListWidgetProviderBase : AppWidgetProvider() {
    abstract val mode: String
    abstract val rootId: Int
    abstract val layoutId: Int
    abstract val listId: Int
    abstract val emptyId: Int
    abstract val headerId: Int

    override fun onUpdate(
        context: Context,
        manager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateOne(context, manager, id)
        }
        WidgetRefreshWorker.ensureScheduled(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        updateOne(context, appWidgetManager, appWidgetId)
    }

    override fun onEnabled(context: Context) {
        WidgetRefreshWorker.ensureScheduled(context)
    }

    fun updateOne(context: Context, manager: AppWidgetManager, appWidgetId: Int) {
        val metrics = WidgetMetrics.from(context, manager, appWidgetId)
        val views = RemoteViews(context.packageName, layoutId)
        val snapshot = WSnapshot.load(context)

        WidgetViews.applyListContainerSizing(
            context = context,
            rv = views,
            rootId = rootId,
            headerId = headerId,
            emptyId = emptyId,
            metrics = metrics
        )

        views.setTextViewText(
            headerId,
            WidgetViews.headerTitle(mode, snapshot, compact = metrics.isCompactWidth)
        )
        views.setTextViewText(
            emptyId,
            if (snapshot == null) "Нет данных · откройте приложение" else "Занятий нет"
        )

        // Передаём ширину виджета и bucket в URI, чтобы фабрика адаптировала шрифты строк
        val adapterIntent = Intent(context, ListWidgetService::class.java).apply {
            putExtra(ListWidgetFactory.EXTRA_MODE, mode)
            putExtra(ListWidgetFactory.EXTRA_WIDTH_DP, metrics.widthDp)
            putExtra(ListWidgetFactory.EXTRA_SCREEN_WIDTH_DP, metrics.screenWidthDp)
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            data = Uri.parse(
                "nhtk://widget/$mode/$appWidgetId/b${metrics.widthBucket}"
            )
        }
        views.setRemoteAdapter(listId, adapterIntent)
        views.setEmptyView(listId, emptyId)

        // Шаблон клика по заголовку и элементам списка
        views.setOnClickPendingIntent(headerId, WidgetViews.openAppIntent(context))
        views.setPendingIntentTemplate(listId, WidgetViews.openAppIntent(context))

        manager.updateAppWidget(appWidgetId, views)
        manager.notifyAppWidgetViewDataChanged(appWidgetId, listId)
    }
}

class TodayWidgetProvider : ListWidgetProviderBase() {
    override val mode = ListModes.TODAY
    override val rootId = R.id.wt_root
    override val layoutId = R.layout.widget_today
    override val listId = R.id.wt_list
    override val emptyId = R.id.wt_empty
    override val headerId = R.id.wt_header

    companion object {
        fun refreshAll(context: Context, manager: AppWidgetManager) {
            val provider = TodayWidgetProvider()
            val ids = manager.getAppWidgetIds(
                ComponentName(context, TodayWidgetProvider::class.java)
            )
            for (id in ids) {
                provider.updateOne(context, manager, id)
            }
        }
    }
}

class UpcomingWidgetProvider : ListWidgetProviderBase() {
    override val mode = ListModes.UPCOMING
    override val rootId = R.id.wu_root
    override val layoutId = R.layout.widget_upcoming
    override val listId = R.id.wu_list
    override val emptyId = R.id.wu_empty
    override val headerId = R.id.wu_header

    companion object {
        fun refreshAll(context: Context, manager: AppWidgetManager) {
            val provider = UpcomingWidgetProvider()
            val ids = manager.getAppWidgetIds(
                ComponentName(context, UpcomingWidgetProvider::class.java)
            )
            for (id in ids) {
                provider.updateOne(context, manager, id)
            }
        }
    }
}
