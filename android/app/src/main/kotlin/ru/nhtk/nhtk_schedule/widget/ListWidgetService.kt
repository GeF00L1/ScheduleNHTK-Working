package ru.nhtk.nhtk_schedule.widget

import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import ru.nhtk.nhtk_schedule.R

/** Сервис списковых виджетов («Сегодня», «Ближайшие занятия»). */
class ListWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        val mode = intent.getStringExtra(ListWidgetFactory.EXTRA_MODE) ?: ListModes.TODAY
        return ListWidgetFactory(applicationContext, mode)
    }
}

class ListWidgetFactory(
    private val context: Context,
    private val mode: String
) : RemoteViewsService.RemoteViewsFactory {

    private var items: List<WLesson> = emptyList()
    private var headerTitle = ""

    override fun onCreate() {}

    override fun onDataSetChanged() {
        val snapshot = WSnapshot.load(context)
        val now = System.currentTimeMillis()
        items = when (mode) {
            ListModes.TODAY -> snapshot?.today ?: emptyList()
            else -> snapshot?.nextLessons(now, 8) ?: emptyList()
        }
        headerTitle = WidgetViews.headerTitle(context, mode, snapshot)
    }

    override fun onDestroy() {
        items = emptyList()
    }

    override fun getCount(): Int = items.size

    override fun getViewAt(position: Int): RemoteViews {
        val rv = RemoteViews(context.packageName, R.layout.item_lesson)
        val lesson = items[position]

        val dayPrefix = if (mode == ListModes.UPCOMING) {
            val fmt = java.text.SimpleDateFormat("d MMMM", java.util.Locale("ru"))
            fmt.format(java.util.Date(lesson.startMs)) + " · "
        } else ""

        rv.setTextViewText(
            R.id.il_time,
            "$dayPrefix${WidgetText.timeRange(lesson)}"
        )
        rv.setTextViewText(R.id.il_subject, lesson.subject)
        val room = lesson.rooms.joinToString(", ")
        rv.setTextViewText(
            R.id.il_room,
            if (room.isNotEmpty()) "Ауд. $room" else ""
        )

        // Тап по элементу открывает приложение
        val fillInIntent = Intent()
        rv.setOnClickFillInIntent(R.id.il_root, fillInIntent)
        return rv
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 1

    override fun getItemId(position: Int): Long = position.toLong()

    override fun hasStableIds(): Boolean = true

    companion object {
        const val EXTRA_MODE = "extra_mode"
    }
}

