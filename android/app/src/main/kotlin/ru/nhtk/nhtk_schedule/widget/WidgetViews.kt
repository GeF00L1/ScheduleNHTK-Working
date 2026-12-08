package ru.nhtk.nhtk_schedule.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import ru.nhtk.nhtk_schedule.MainActivity
import ru.nhtk.nhtk_schedule.R
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Размеры конкретного экземпляра виджета и экрана для адаптивной вёрстки. */
data class WidgetMetrics(
    val widthDp: Int,
    val heightDp: Int,
    val screenWidthDp: Int
) {
    val isCompactWidth: Boolean get() = widthDp < 220 || screenWidthDp < 340
    val isWideWidth: Boolean get() = widthDp >= 300
    val isExtraWide: Boolean get() = widthDp >= 420
    val isCompactHeight: Boolean get() = heightDp in 1..115
    val isTallHeight: Boolean get() = heightDp >= 165

    /** Категория ширины (0..3) для кеша фабрики списка. */
    val widthBucket: Int
        get() = when {
            isCompactWidth -> 0
            isExtraWide -> 3
            isWideWidth -> 2
            else -> 1
        }

    companion object {
        fun from(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int
        ): WidgetMetrics {
            val config = context.resources.configuration
            val isLandscape = config.orientation == Configuration.ORIENTATION_LANDSCAPE
            val screenW = config.screenWidthDp.takeIf { it > 0 } ?: 360
            val options = try {
                manager.getAppWidgetOptions(appWidgetId)
            } catch (_: Exception) {
                null
            }
            val rawW = if (options != null) {
                if (isLandscape) {
                    options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)
                } else {
                    options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
                }
            } else {
                0
            }
            val rawH = if (options != null) {
                val h = if (isLandscape) {
                    options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
                } else {
                    options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
                }
                if (h > 0) h else options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
            } else {
                0
            }
            val effectiveW = if (rawW > 0) rawW else (screenW - 32).coerceAtLeast(220)
            val effectiveH = if (rawH > 0) rawH else 140
            return WidgetMetrics(
                widthDp = effectiveW,
                heightDp = effectiveH,
                screenWidthDp = screenW
            )
        }
    }
}

/** Построение адаптивных RemoteViews для виджетов расписания. */
object WidgetViews {

    private fun dpToPx(context: Context, dp: Int): Int =
        (dp * context.resources.displayMetrics.density).toInt()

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

    private fun applySingleCardTypography(
        context: Context,
        rv: RemoteViews,
        metrics: WidgetMetrics,
        rootId: Int,
        labelId: Int,
        subjectId: Int,
        timeId: Int,
        roomId: Int,
        teacherId: Int,
        countdownId: Int
    ) {
        val padH: Int
        val padV: Int
        val labelSp: Float
        val subjectSp: Float
        val timeSp: Float
        val roomSp: Float
        val teacherSp: Float
        val countdownSp: Float

        when {
            metrics.isCompactWidth -> {
                padH = 11
                padV = if (metrics.isCompactHeight) 9 else 11
                labelSp = 12.5f
                subjectSp = if (metrics.isCompactHeight) 16f else 17f
                timeSp = 14.5f
                roomSp = 13.5f
                teacherSp = 13f
                countdownSp = 14f
            }
            metrics.isExtraWide -> {
                padH = 18
                padV = 16
                labelSp = 16f
                subjectSp = 23f
                timeSp = 18.5f
                roomSp = 17f
                teacherSp = 16f
                countdownSp = 18f
            }
            metrics.isWideWidth -> {
                padH = 16
                padV = if (metrics.isCompactHeight) 11 else 14
                labelSp = 15f
                subjectSp = if (metrics.isCompactHeight) 19f else 21f
                timeSp = 17.5f
                roomSp = 16f
                teacherSp = 15f
                countdownSp = 16.5f
            }
            else -> {
                padH = 14
                padV = if (metrics.isCompactHeight) 10 else 13
                labelSp = 14f
                subjectSp = if (metrics.isCompactHeight) 17.5f else 19.5f
                timeSp = 16f
                roomSp = 15f
                teacherSp = 14f
                countdownSp = 15.5f
            }
        }

        val subjectMaxLines = when {
            metrics.isCompactHeight -> 2
            metrics.isTallHeight || metrics.isWideWidth -> 3
            else -> 2
        }

        rv.setViewPadding(
            rootId,
            dpToPx(context, padH),
            dpToPx(context, padV),
            dpToPx(context, padH),
            dpToPx(context, padV)
        )
        rv.setTextViewTextSize(labelId, TypedValue.COMPLEX_UNIT_SP, labelSp)
        rv.setTextViewTextSize(subjectId, TypedValue.COMPLEX_UNIT_SP, subjectSp)
        rv.setTextViewTextSize(timeId, TypedValue.COMPLEX_UNIT_SP, timeSp)
        rv.setTextViewTextSize(roomId, TypedValue.COMPLEX_UNIT_SP, roomSp)
        rv.setTextViewTextSize(teacherId, TypedValue.COMPLEX_UNIT_SP, teacherSp)
        rv.setTextViewTextSize(countdownId, TypedValue.COMPLEX_UNIT_SP, countdownSp)
        rv.setInt(subjectId, "setMaxLines", subjectMaxLines)
    }

    private fun setTextOrGone(rv: RemoteViews, viewId: Int, text: String, forceHide: Boolean = false) {
        if (forceHide || text.isBlank()) {
            rv.setTextViewText(viewId, "")
            rv.setViewVisibility(viewId, View.GONE)
        } else {
            rv.setTextViewText(viewId, text)
            rv.setViewVisibility(viewId, View.VISIBLE)
        }
    }

    /** Виджет «Следующая пара». */
    fun buildNextLesson(context: Context, metrics: WidgetMetrics): RemoteViews {
        val rv = RemoteViews(context.packageName, R.layout.widget_next_pair)
        applySingleCardTypography(
            context = context,
            rv = rv,
            metrics = metrics,
            rootId = R.id.wnp_root,
            labelId = R.id.wnp_label,
            subjectId = R.id.wnp_subject,
            timeId = R.id.wnp_time,
            roomId = R.id.wnp_room,
            teacherId = R.id.wnp_teacher,
            countdownId = R.id.wnp_countdown
        )

        val snapshot = WSnapshot.load(context)
        val now = System.currentTimeMillis()

        if (snapshot == null) {
            rv.setTextViewText(R.id.wnp_label, "Расписание НХТК")
            rv.setTextViewText(R.id.wnp_subject, "Нет данных")
            setTextOrGone(rv, R.id.wnp_time, "Откройте приложение для синхронизации")
            setTextOrGone(rv, R.id.wnp_room, "")
            setTextOrGone(rv, R.id.wnp_teacher, "")
            setTextOrGone(rv, R.id.wnp_countdown, "")
            rv.setOnClickPendingIntent(R.id.wnp_root, openAppIntent(context))
            return rv
        }

        val groupSuffix = snapshot.group?.let { " · $it" } ?: ""
        rv.setTextViewText(
            R.id.wnp_label,
            if (metrics.isCompactWidth && snapshot.group != null) {
                "Группа ${snapshot.group}"
            } else {
                "Расписание НХТК$groupSuffix"
            }
        )

        val current = snapshot.currentLesson(now)
        val target = current ?: snapshot.nextLesson(now)

        if (target == null) {
            rv.setTextViewText(R.id.wnp_subject, "Занятий больше нет")
            setTextOrGone(rv, R.id.wnp_time, "На сегодня пар не запланировано")
            setTextOrGone(rv, R.id.wnp_room, "")
            setTextOrGone(rv, R.id.wnp_teacher, "")
            setTextOrGone(rv, R.id.wnp_countdown, "")
        } else {
            rv.setTextViewText(R.id.wnp_subject, target.subject)
            val pairPrefix = if (target.pair != null && !metrics.isCompactWidth) {
                "${target.pair} пара · "
            } else {
                ""
            }
            val room = target.rooms.joinToString(", ")
            if (metrics.isCompactHeight && room.isNotEmpty()) {
                // При малой высоте объединяем время и аудиторию в одну строку.
                setTextOrGone(rv, R.id.wnp_time, "$pairPrefix${WidgetText.timeRange(target)} · ауд. $room")
                setTextOrGone(rv, R.id.wnp_room, "")
            } else {
                setTextOrGone(rv, R.id.wnp_time, "$pairPrefix${WidgetText.timeRange(target)}")
                setTextOrGone(rv, R.id.wnp_room, if (room.isNotEmpty()) "Ауд. $room" else "")
            }
            val teacher = target.teachers.joinToString(", ")
            setTextOrGone(rv, R.id.wnp_teacher, teacher, forceHide = metrics.isCompactHeight)
            setTextOrGone(
                rv,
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
    fun buildCurrentLesson(context: Context, metrics: WidgetMetrics): RemoteViews {
        val rv = RemoteViews(context.packageName, R.layout.widget_current)
        applySingleCardTypography(
            context = context,
            rv = rv,
            metrics = metrics,
            rootId = R.id.wc_root,
            labelId = R.id.wc_label,
            subjectId = R.id.wc_subject,
            timeId = R.id.wc_time,
            roomId = R.id.wc_room,
            teacherId = R.id.wc_teacher,
            countdownId = R.id.wc_countdown
        )

        val snapshot = WSnapshot.load(context)
        val now = System.currentTimeMillis()

        if (snapshot == null) {
            rv.setTextViewText(R.id.wc_label, "Текущая пара")
            rv.setTextViewText(R.id.wc_subject, "Нет данных")
            setTextOrGone(rv, R.id.wc_time, "Откройте приложение")
            setTextOrGone(rv, R.id.wc_room, "")
            setTextOrGone(rv, R.id.wc_teacher, "")
            setTextOrGone(rv, R.id.wc_countdown, "")
            rv.setOnClickPendingIntent(R.id.wc_root, openAppIntent(context))
            return rv
        }

        val current = snapshot.currentLesson(now)
        val target = current ?: snapshot.nextLesson(now)
        val groupTag = if (!metrics.isCompactWidth && snapshot.group != null) {
            " · ${snapshot.group}"
        } else {
            ""
        }

        if (target == null) {
            rv.setTextViewText(R.id.wc_label, "Текущая пара$groupTag")
            rv.setTextViewText(R.id.wc_subject, "Занятий нет")
            setTextOrGone(rv, R.id.wc_time, "")
            setTextOrGone(rv, R.id.wc_room, "")
            setTextOrGone(rv, R.id.wc_teacher, "")
            setTextOrGone(rv, R.id.wc_countdown, "")
        } else {
            rv.setTextViewText(
                R.id.wc_label,
                if (current != null) "Текущая пара$groupTag" else "Ближайшая пара$groupTag"
            )
            rv.setTextViewText(R.id.wc_subject, target.subject)
            val pairPrefix = if (target.pair != null && !metrics.isCompactWidth) {
                "${target.pair} пара · "
            } else {
                ""
            }
            val room = target.rooms.joinToString(", ")
            if (metrics.isCompactHeight && room.isNotEmpty()) {
                setTextOrGone(rv, R.id.wc_time, "$pairPrefix${WidgetText.timeRange(target)} · ауд. $room")
                setTextOrGone(rv, R.id.wc_room, "")
            } else {
                setTextOrGone(rv, R.id.wc_time, "$pairPrefix${WidgetText.timeRange(target)}")
                setTextOrGone(rv, R.id.wc_room, if (room.isNotEmpty()) "Ауд. $room" else "")
            }
            val teacher = target.teachers.joinToString(", ")
            setTextOrGone(rv, R.id.wc_teacher, teacher, forceHide = metrics.isCompactHeight)
            setTextOrGone(
                rv,
                R.id.wc_countdown,
                if (current != null) {
                    "До конца: ${WidgetText.hhmm(current.endMs)}"
                } else {
                    WidgetText.timeUntilText(now, target.startMs)
                }
            )
        }
        rv.setOnClickPendingIntent(R.id.wc_root, openAppIntent(context))
        return rv
    }

    /** Адаптация размеров заголовка и отступов контейнера спискового виджета. */
    fun applyListContainerSizing(
        context: Context,
        rv: RemoteViews,
        rootId: Int,
        headerId: Int,
        emptyId: Int,
        metrics: WidgetMetrics
    ) {
        val pad = when {
            metrics.isCompactWidth -> 10
            metrics.isExtraWide -> 18
            metrics.isWideWidth -> 15
            else -> 13
        }
        val headerSp = when {
            metrics.isCompactWidth -> 14.5f
            metrics.isExtraWide -> 19f
            metrics.isWideWidth -> 17.5f
            else -> 16f
        }
        val emptySp = when {
            metrics.isCompactWidth -> 14f
            metrics.isWideWidth -> 16.5f
            else -> 15.5f
        }
        val px = dpToPx(context, pad)
        rv.setViewPadding(rootId, px, px, px, px)
        rv.setTextViewTextSize(headerId, TypedValue.COMPLEX_UNIT_SP, headerSp)
        rv.setTextViewTextSize(emptyId, TypedValue.COMPLEX_UNIT_SP, emptySp)
    }

    /** Заголовок для списковых виджетов с учётом ширины. */
    fun headerTitle(
        mode: String,
        snapshot: WSnapshot?,
        compact: Boolean = false
    ): String {
        val groupSuffix = if (!compact && snapshot?.group != null) " · ${snapshot.group}" else ""
        return when (mode) {
            ListModes.TODAY -> {
                val pattern = if (compact) "EEE, d MMM" else "EEEE, d MMMM"
                val fmt = SimpleDateFormat(pattern, Locale("ru")).apply {
                    timeZone = WidgetText.collegeTz
                }
                val dateText = fmt.format(Date()).replaceFirstChar { it.uppercase(Locale("ru")) }
                "$dateText$groupSuffix"
            }
            else -> if (compact) "Ближайшие" else "Ближайшие занятия$groupSuffix"
        }
    }
}

object ListModes {
    const val TODAY = "today"
    const val UPCOMING = "upcoming"
}
