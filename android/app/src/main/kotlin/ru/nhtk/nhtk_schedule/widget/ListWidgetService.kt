package ru.nhtk.nhtk_schedule.widget

import android.content.Context
import android.content.Intent
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import ru.nhtk.nhtk_schedule.R
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Сервис списковых виджетов («Сегодня», «Ближайшие занятия») с адаптацией шрифтов. */
class ListWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        val mode = intent.getStringExtra(ListWidgetFactory.EXTRA_MODE) ?: ListModes.TODAY
        val widthDp = intent.getIntExtra(ListWidgetFactory.EXTRA_WIDTH_DP, 260)
        val screenWidthDp = intent.getIntExtra(ListWidgetFactory.EXTRA_SCREEN_WIDTH_DP, 360)
        return ListWidgetFactory(applicationContext, mode, widthDp, screenWidthDp)
    }
}

class ListWidgetFactory(
    private val context: Context,
    private val mode: String,
    private val widthDp: Int,
    private val screenWidthDp: Int
) : RemoteViewsService.RemoteViewsFactory {

    private var items: List<WLesson> = emptyList()

    private val isCompact: Boolean get() = widthDp < 220 || screenWidthDp < 340
    private val isWide: Boolean get() = widthDp >= 300
    private val isExtraWide: Boolean get() = widthDp >= 420

    override fun onCreate() {}

    override fun onDataSetChanged() {
        val snapshot = WSnapshot.load(context)
        val now = System.currentTimeMillis()
        items = when (mode) {
            ListModes.TODAY -> snapshot?.today ?: emptyList()
            else -> snapshot?.nextLessons(now, 10) ?: emptyList()
        }
    }

    override fun onDestroy() {
        items = emptyList()
    }

    override fun getCount(): Int = items.size

    override fun getViewAt(position: Int): RemoteViews {
        val rv = RemoteViews(context.packageName, R.layout.item_lesson)
        if (position !in items.indices) return rv
        val lesson = items[position]

        val timeSp: Float
        val subjectSp: Float
        val detailSp: Float
        val subjectMaxLines: Int

        when {
            isCompact -> {
                timeSp = 14f
                subjectSp = 15.5f
                detailSp = 13f
                subjectMaxLines = 2
            }
            isExtraWide -> {
                timeSp = 17.5f
                subjectSp = 20f
                detailSp = 15.5f
                subjectMaxLines = 3
            }
            isWide -> {
                timeSp = 16f
                subjectSp = 18.5f
                detailSp = 14.5f
                subjectMaxLines = 3
            }
            else -> {
                timeSp = 15f
                subjectSp = 17f
                detailSp = 14f
                subjectMaxLines = 2
            }
        }

        rv.setTextViewTextSize(R.id.il_time, TypedValue.COMPLEX_UNIT_SP, timeSp)
        rv.setTextViewTextSize(R.id.il_subject, TypedValue.COMPLEX_UNIT_SP, subjectSp)
        rv.setTextViewTextSize(R.id.il_room, TypedValue.COMPLEX_UNIT_SP, detailSp)
        rv.setInt(R.id.il_subject, "setMaxLines", subjectMaxLines)

        val dayPrefix = if (mode == ListModes.UPCOMING) {
            val pattern = if (isCompact) "d MMM" else "d MMMM"
            val fmt = SimpleDateFormat(pattern, Locale("ru")).apply {
                timeZone = WidgetText.collegeTz
            }
            fmt.format(Date(lesson.startMs)) + " · "
        } else {
            ""
        }

        val pairPrefix = if (!isCompact && lesson.pair != null) {
            "${lesson.pair} пара · "
        } else {
            ""
        }

        val room = lesson.rooms.joinToString(", ")
        val active = System.currentTimeMillis() in lesson.startMs until lesson.endMs
        rv.setInt(R.id.il_root, "setBackgroundResource",
            if (active) R.drawable.widget_active else R.drawable.widget_lesson)

        rv.setTextViewText(
            R.id.il_time,
            "$dayPrefix$pairPrefix${WidgetText.timeRange(lesson)}"
        )
        rv.setTextViewText(R.id.il_subject, lesson.subject)

        val teachers = lesson.teachers.joinToString(", ")
        val marks = lesson.marks.joinToString(", ")
        val secondaryParts = mutableListOf<String>()
        if (room.isNotEmpty()) secondaryParts.add("Ауд. $room")
        if (marks.isNotEmpty()) secondaryParts.add(marks)
        if (!isCompact && teachers.isNotEmpty()) secondaryParts.add(teachers)
        val secondary = secondaryParts.joinToString(" · ")

        if (secondary.isEmpty()) {
            rv.setTextViewText(R.id.il_room, "")
            rv.setViewVisibility(R.id.il_room, View.GONE)
        } else {
            rv.setTextViewText(R.id.il_room, secondary)
            rv.setViewVisibility(R.id.il_room, View.VISIBLE)
        }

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
        const val EXTRA_WIDTH_DP = "extra_width_dp"
        const val EXTRA_SCREEN_WIDTH_DP = "extra_screen_width_dp"
    }
}
