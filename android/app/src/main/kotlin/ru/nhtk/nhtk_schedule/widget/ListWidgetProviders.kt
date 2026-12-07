package ru.nhtk.nhtk_schedule.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews
import ru.nhtk.nhtk_schedule.R

/**
 * Провайдеры четырёх виджетов:
 *  - NextLessonWidgetProvider  «Следующая пара»
 *  - CurrentLessonWidgetProvider «Текущая пара»
 *  - TodayWidgetProvider  «Расписание на сегодня»
 *  - UpcomingWidgetProvider «Ближайшие занятия»
 */
class NextLessonWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        refreshAll(context, appWidgetManager)
        WidgetRefreshWorker.ensureScheduled(context)
    }

    override fun onEnabled(context: Context) {
        WidgetRefreshWorker.ensureScheduled(context)
    }

    companion object {
        fun refreshAll(context: Context, manager: AppWidgetManager) {
            val views = WidgetViews.buildNextLesson(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, NextLessonWidgetProvider::class.java)
            )
            for (id in ids) {
                manager.updateAppWidget(id, views)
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
        refreshAll(context, appWidgetManager)
        WidgetRefreshWorker.ensureScheduled(context)
    }

    override fun onEnabled(context: Context) {
        WidgetRefreshWorker.ensureScheduled(context)
    }

    companion object {
        fun refreshAll(context: Context, manager: AppWidgetManager) {
            val views = WidgetViews.buildCurrentLesson(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, CurrentLessonWidgetProvider::class.java)
            )
            for (id in ids) {
                manager.updateAppWidget(id, views)
            }
        }
    }
}

/** Базовый провайдер для списковых виджетов. */
abstract class ListWidgetProviderBase : AppWidgetProvider() {
    abstract val mode: String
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

    override fun onEnabled(context: Context) {
        WidgetRefreshWorker.ensureScheduled(context)
    }

    fun updateOne(context: Context, manager: AppWidgetManager, appWidgetId: Int) {
        val views = RemoteViews(context.packageName, layoutId)
        val snapshot = WSnapshot.load(context)

        views.setTextViewText(headerId, WidgetViews.headerTitle(context, mode, snapshot))
        views.setTextViewText(
            emptyId,
            if (snapshot == null) "Нет данных · откройте приложение" else "Занятий нет"
        )

        // Адаптер списка
        val adapterIntent = Intent(context, ListWidgetService::class.java).apply {
            putExtra(ListWidgetFactory.EXTRA_MODE, mode)
            data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
        }
        views.setRemoteAdapter(listId, adapterIntent)
        views.setEmptyView(listId, emptyId)

        // Шаблон клика по элементам списка
        views.setPendingIntentTemplate(listId, WidgetViews.openAppIntent(context))

        manager.updateAppWidget(appWidgetId, views)
        manager.notifyAppWidgetViewDataChanged(appWidgetId, listId)
    }
}

class TodayWidgetProvider : ListWidgetProviderBase() {
    override val mode = ListModes.TODAY
    override val layoutId = R.layout.widget_today
    override val listId = R.id.wt_list
    override val emptyId = R.id.wt_empty
    override val headerId = R.id.wt_header
}

class UpcomingWidgetProvider : ListWidgetProviderBase() {
    override val mode = ListModes.UPCOMING
    override val layoutId = R.layout.widget_upcoming
    override val listId = R.id.wu_list
    override val emptyId = R.id.wu_empty
    override val headerId = R.id.wu_header
}

