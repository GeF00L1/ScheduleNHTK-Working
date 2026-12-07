package ru.nhtk.nhtk_schedule.widget

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import ru.nhtk.nhtk_schedule.MainActivity
import ru.nhtk.nhtk_schedule.R
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Построение RemoteViews для виджетов «Следующая пара» и «Текущая пара». */
object WidgetViews {

    fun openAppIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = "ru.nhtk.nhtk_schedule.OPEN_SCHEDULE"
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        return PendingIntent.getActivity(
            context,
            1001,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    /** Виджет «Следующая пара». */
    fun buildNextLesson(context: Context): RemoteViews {
        val rv = RemoteViews(context.packageName, R.layout.widget_next_pair)
        val snapshot = WSnapshot.load(context)
        val now = System.currentTimeMillis()

        if (snapshot == null) {
            rv.setTextViewText(R.id.wnp_label, "Расписание НХТК")
            rv.setTextViewText(R.id.wnp_subject, "Нет данных")
            rv.setTextViewText(R.id.wnp_time, "Откройте приложение для синхронизации")
            rv.setTextViewText(R.id.wnp_room, "")
            rv.setTextViewText(R.id.wnp_teacher, "")
            rv.setTextViewText(R.id.wnp_countdown, "")
            rv.setOnClickPendingIntent(R.id.wnp_root, openAppIntent(context))
            return rv
        }

        rv.setTextViewText(R.id.wnp_label, "Расписание НХТК · ${snapshot.group ?: ""}")

        val current = snapshot.currentLesson(now)
        val target = current ?: snapshot.nextLesson(now)

        if (target == null) {
            rv.setTextViewText(R.id.wnp_subject, "Занятий больше нет")
            rv.setTextViewText(R.id.wnp_time, "На сегодня пар не запланировано")
            rv.setTextViewText(R.id.wnp_room, "")
            rv.setTextViewText(R.id.wnp_teacher, "")
            rv.setTextViewText(R.id.wnp_countdown, "")
        } else {
            rv.setTextViewText(R.id.wnp_subject, target.subject)
            rv.setTextViewText(R.id.wnp_time, WidgetText.timeRange(target))
            val room = target.rooms.joinToString(", ")
            val teacher = target.teachers.joinToString(", ")
            rv.setTextViewText(
                R.id.wnp_room,
                if (room.isNotEmpty()) "Ауд. $room" else ""
            )
            rv.setTextViewText(R.id.wnp_teacher, teacher)
            rv.setTextViewText(
                R.id.wnp_countdown,
                if (current != null) {
                    "Идёт сейчас · до ${WidgetText.hhmm(current.endMs)}"
                } else {
                    WidgetText.timeUntilText(now, target.startMs)
                }
            )
        }
        rv.setOnClickPendingIntent(R.id.wnp_root, openAppIntent(context))
        return rv
    }

    /** Виджет «Текущая пара» (или ближайшая следующая). */
    fun buildCurrentLesson(context: Context): RemoteViews {
        val rv = RemoteViews(context.packageName, R.layout.widget_current)
        val snapshot = WSnapshot.load(context)
        val now = System.currentTimeMillis()

        if (snapshot == null) {
            rv.setTextViewText(R.id.wc_label, "Текущая пара")
            rv.setTextViewText(R.id.wc_subject, "Нет данных")
            rv.setTextViewText(R.id.wc_time, "")
            rv.setTextViewText(R.id.wc_room, "")
            rv.setTextViewText(R.id.wc_teacher, "")
            rv.setTextViewText(R.id.wc_countdown, "")
            rv.setOnClickPendingIntent(R.id.wc_root, openAppIntent(context))
            return rv
        }

        val current = snapshot.currentLesson(now)
        val target = current ?: snapshot.nextLesson(now)

        if (target == null) {
            rv.setTextViewText(R.id.wc_label, "Текущая пара")
            rv.setTextViewText(R.id.wc_subject, "Занятий нет")
            rv.setTextViewText(R.id.wc_time, "")
            rv.setTextViewText(R.id.wc_room, "")
            rv.setTextViewText(R.id.wc_teacher, "")
            rv.setTextViewText(R.id.wc_countdown, "")
        } else if (current != null) {
            rv.setTextViewText(R.id.wc_label, "Текущая пара")
            rv.setTextViewText(R.id.wc_subject, target.subject)
            rv.setTextViewText(R.id.wc_time, WidgetText.timeRange(target))
            rv.setTextViewText(
                R.id.wc_room,
                if (target.rooms.isNotEmpty()) "Ауд. ${target.rooms.joinToString(", ")}" else ""
            )
            rv.setTextViewText(R.id.wc_teacher, target.teachers.joinToString(", "))
            rv.setTextViewText(
                R.id.wc_countdown,
                "до конца: ${WidgetText.hhmm(current.endMs)}"
            )
        } else {
            rv.setTextViewText(R.id.wc_label, "Ближайшая пара")
            rv.setTextViewText(R.id.wc_subject, target.subject)
            rv.setTextViewText(R.id.wc_time, WidgetText.timeRange(target))
            rv.setTextViewText(
                R.id.wc_room,
                if (target.rooms.isNotEmpty()) "Ауд. ${target.rooms.joinToString(", ")}" else ""
            )
            rv.setTextViewText(R.id.wc_teacher, target.teachers.joinToString(", "))
            rv.setTextViewText(
                R.id.wc_countdown,
                WidgetText.timeUntilText(now, target.startMs)
            )
        }
        rv.setOnClickPendingIntent(R.id.wc_root, openAppIntent(context))
        return rv
    }

    /** Заголовок для списковых виджетов. */
    fun headerTitle(context: Context, mode: String, snapshot: WSnapshot?): String {
        return when (mode) {
            ListModes.TODAY -> {
                val fmt = SimpleDateFormat("EEEE, d MMMM", Locale("ru"))
                fmt.format(Date()).replaceFirstChar { it.uppercase(Locale("ru")) }
            }
            else -> "Ближайшие занятия"
        }
    }
}

object ListModes {
    const val TODAY = "today"
    const val UPCOMING = "upcoming"
}

