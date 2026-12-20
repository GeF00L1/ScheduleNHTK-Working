package ru.nhtk.nhtk_schedule.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.os.Build
import android.os.SystemClock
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
    val isTallHeight: Boolean get() = heightDp >= 220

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

/** Построение адаптивных RemoteViews для виджетов расписания с таймерами пар и перемен. */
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
        countdownId: Int,
        chronoId: Int
    ) {
        val short = metrics.heightDp < 145
        val narrow = metrics.isCompactWidth
        val padH = if (narrow) 11 else if (metrics.isWideWidth) 17 else 14
        val padV = when {
            metrics.heightDp < 95 -> 3
            short -> 8
            else -> 13
        }
        val labelSp = if (short) 11f else if (narrow) 12f else 13f
        val subjectSp = when {
            metrics.isCompactHeight -> 14f
            narrow || short -> 16f
            metrics.isExtraWide -> 20f
            else -> 18f
        }
        val timeSp = if (short) 12f else if (narrow) 13f else 14f
        val roomSp = if (narrow) 12f else 13f
        val teacherSp = roomSp
        val countdownSp = if (short || narrow) 11f else 13f
        val chronoSp = countdownSp
        val subjectMaxLines = when {
            metrics.heightDp < 130 -> 1
            metrics.heightDp >= 240 -> 3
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
        rv.setTextViewTextSize(chronoId, TypedValue.COMPLEX_UNIT_SP, chronoSp)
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

    private fun bindCountdownRow(
        rv: RemoteViews,
        timerRowId: Int,
        countdownId: Int,
        chronoId: Int,
        label: String,
        targetEpochMs: Long?,
        nowMs: Long,
        showLiveChrono: Boolean,
        liveLabel: String = label
    ) {
        if (label.isBlank()) {
            rv.setTextViewText(countdownId, "")
            rv.setChronometer(chronoId, SystemClock.elapsedRealtime(), null, false)
            rv.setViewVisibility(chronoId, View.GONE)
            rv.setViewVisibility(timerRowId, View.GONE)
            return
        }

        rv.setViewVisibility(timerRowId, View.VISIBLE)
        rv.setTextViewText(countdownId, label)
        rv.setViewVisibility(countdownId, View.VISIBLE)

        val diff = if (targetEpochMs != null) targetEpochMs - nowMs else 0L
        if (showLiveChrono &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
            diff in 1_000L..(12L * 3600_000L)
        ) {
            rv.setTextViewText(countdownId, liveLabel)
            val baseRealtime = SystemClock.elapsedRealtime() + diff
            rv.setChronometerCountDown(chronoId, true)
            rv.setChronometer(chronoId, baseRealtime, null, true)
            rv.setViewVisibility(chronoId, View.VISIBLE)
        } else {
            rv.setChronometer(chronoId, SystemClock.elapsedRealtime(), null, false)
            rv.setViewVisibility(chronoId, View.GONE)
        }
    }

    /** Виджет «Следующая пара» (с таймером до конца пары и таймером перемены). */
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
            countdownId = R.id.wnp_countdown,
            chronoId = R.id.wnp_chrono
        )

        bindSingleLessonCard(
            rv = rv,
            snapshot = WSnapshot.load(context),
            metrics = metrics,
            isCurrentWidget = false,
            rootId = R.id.wnp_root,
            labelId = R.id.wnp_label,
            subjectId = R.id.wnp_subject,
            timeId = R.id.wnp_time,
            roomId = R.id.wnp_room,
            teacherId = R.id.wnp_teacher,
            timerRowId = R.id.wnp_timer_row,
            countdownId = R.id.wnp_countdown,
            chronoId = R.id.wnp_chrono,
            context = context
        )
        return rv
    }

    /** Виджет «Текущая пара» (с таймером до конца пары и таймером перемены). */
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
            countdownId = R.id.wc_countdown,
            chronoId = R.id.wc_chrono
        )

        bindSingleLessonCard(
            rv = rv,
            snapshot = WSnapshot.load(context),
            metrics = metrics,
            isCurrentWidget = true,
            rootId = R.id.wc_root,
            labelId = R.id.wc_label,
            subjectId = R.id.wc_subject,
            timeId = R.id.wc_time,
            roomId = R.id.wc_room,
            teacherId = R.id.wc_teacher,
            timerRowId = R.id.wc_timer_row,
            countdownId = R.id.wc_countdown,
            chronoId = R.id.wc_chrono,
            context = context
        )
        return rv
    }

    private fun bindSingleLessonCard(
        rv: RemoteViews,
        snapshot: WSnapshot?,
        metrics: WidgetMetrics,
        isCurrentWidget: Boolean,
        rootId: Int,
        labelId: Int,
        subjectId: Int,
        timeId: Int,
        roomId: Int,
        teacherId: Int,
        timerRowId: Int,
        countdownId: Int,
        chronoId: Int,
        context: Context
    ) {
        val now = System.currentTimeMillis()
        rv.setOnClickPendingIntent(rootId, openAppIntent(context))

        if (snapshot == null) {
            rv.setViewVisibility(R.id.widget_badge, View.GONE)
            rv.setTextViewText(labelId, if (isCurrentWidget) "Текущая пара" else "Расписание НХТК")
            rv.setTextViewText(subjectId, "Нет данных")
            setTextOrGone(rv, timeId, "Откройте приложение для синхронизации")
            setTextOrGone(rv, roomId, "")
            setTextOrGone(rv, teacherId, "")
            bindCountdownRow(rv, timerRowId, countdownId, chronoId, "", null, now, false)
            return
        }

        setTextOrGone(rv, R.id.widget_badge, snapshot.group.orEmpty(),
            forceHide = metrics.widthDp < 260 || metrics.isCompactHeight)

        val status = snapshot.resolveStatus(now)
        val showChrono = !metrics.isCompactWidth && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N

        when (status.phase) {
            WDayPhase.IN_LESSON -> {
                val lesson = status.currentLesson!!
                rv.setTextViewText(labelId, "Идёт пара")
                rv.setTextViewText(subjectId, lesson.subject)
                bindLessonDetails(rv, lesson, metrics, timeId, roomId, teacherId)

                val leftHm = WidgetText.durationHm(lesson.endMs - now)
                val timerText = if (metrics.isCompactWidth) {
                    "До конца: $leftHm"
                } else {
                    "Конец пары через $leftHm"
                }
                bindCountdownRow(
                    rv = rv,
                    timerRowId = timerRowId,
                    countdownId = countdownId,
                    chronoId = chronoId,
                    label = timerText,
                    liveLabel = "До конца",
                    targetEpochMs = lesson.endMs,
                    nowMs = now,
                    showLiveChrono = showChrono
                )
            }

            WDayPhase.ON_BREAK -> {
                val prev = status.previousTodayLesson!!
                val next = status.nextLesson!!
                val breakRange = "${WidgetText.hhmm(prev.endMs)}–${WidgetText.hhmm(next.startMs)}"
                rv.setTextViewText(
                    labelId,
                    if (metrics.isCompactWidth) "Сейчас перемена" else "Перемена ($breakRange)"
                )
                rv.setTextViewText(subjectId, "Далее: ${next.subject}")
                bindLessonDetails(rv, next, metrics, timeId, roomId, teacherId)

                val leftHm = WidgetText.durationHm(next.startMs - now)
                val timerText = if (metrics.isCompactWidth) {
                    "Перемена: $leftHm"
                } else {
                    "Перемена закончится через $leftHm"
                }
                bindCountdownRow(
                    rv = rv,
                    timerRowId = timerRowId,
                    countdownId = countdownId,
                    chronoId = chronoId,
                    label = timerText,
                    liveLabel = "Перемена",
                    targetEpochMs = next.startMs,
                    nowMs = now,
                    showLiveChrono = showChrono
                )
            }

            WDayPhase.BEFORE_TODAY_LESSONS -> {
                val next = status.nextLesson!!
                rv.setTextViewText(
                    labelId,
                    if (isCurrentWidget) "Ближайшая пара" else "Следующая пара"
                )
                rv.setTextViewText(subjectId, next.subject)
                bindLessonDetails(rv, next, metrics, timeId, roomId, teacherId)

                val leftHm = WidgetText.durationHm(next.startMs - now)
                val timerText = if (metrics.isCompactWidth) {
                    "Через $leftHm"
                } else {
                    "Начнётся через $leftHm"
                }
                bindCountdownRow(
                    rv = rv,
                    timerRowId = timerRowId,
                    countdownId = countdownId,
                    chronoId = chronoId,
                    label = timerText,
                    liveLabel = "До начала",
                    targetEpochMs = next.startMs,
                    nowMs = now,
                    showLiveChrono = showChrono
                )
            }

            WDayPhase.FUTURE_DAY_LESSON -> {
                val next = status.nextLesson!!
                val dayFmt = SimpleDateFormat(
                    if (metrics.isCompactWidth) "d MMM" else "EEE, d MMM",
                    Locale("ru")
                ).apply { timeZone = WidgetText.collegeTz }
                val dateLabel = dayFmt.format(Date(next.startMs))

                rv.setTextViewText(labelId, "Следующая · $dateLabel")
                rv.setTextViewText(subjectId, next.subject)
                bindLessonDetails(rv, next, metrics, timeId, roomId, teacherId)

                val leftHm = WidgetText.durationHm(next.startMs - now)
                bindCountdownRow(
                    rv = rv,
                    timerRowId = timerRowId,
                    countdownId = countdownId,
                    chronoId = chronoId,
                    label = "Через $leftHm",
                    targetEpochMs = next.startMs,
                    nowMs = now,
                    showLiveChrono = false
                )
            }

            WDayPhase.NONE -> {
                rv.setTextViewText(
                    labelId,
                    if (isCurrentWidget) "Текущая пара" else "Расписание НХТК"
                )
                rv.setTextViewText(subjectId, "Занятий больше нет")
                setTextOrGone(rv, timeId, "На сегодня пар не запланировано")
                setTextOrGone(rv, roomId, "")
                setTextOrGone(rv, teacherId, "")
                bindCountdownRow(rv, timerRowId, countdownId, chronoId, "", null, now, false)
            }
        }
    }

    private fun bindLessonDetails(
        rv: RemoteViews,
        lesson: WLesson,
        metrics: WidgetMetrics,
        timeId: Int,
        roomId: Int,
        teacherId: Int
    ) {
        val pairPrefix = if (lesson.pair != null && !metrics.isCompactWidth) {
            "${lesson.pair} пара · "
        } else {
            ""
        }
        val room = lesson.rooms.joinToString(", ")
        if (metrics.heightDp < 182 && room.isNotEmpty()) {
            setTextOrGone(rv, timeId, "$pairPrefix${WidgetText.timeRange(lesson)} · ауд. $room")
            setTextOrGone(rv, roomId, "")
        } else {
            setTextOrGone(rv, timeId, "$pairPrefix${WidgetText.timeRange(lesson)}")
            setTextOrGone(rv, roomId, if (room.isNotEmpty()) "Ауд. $room" else "")
        }
        val teacher = lesson.teachers.joinToString(", ")
        setTextOrGone(rv, teacherId, teacher, forceHide = metrics.heightDp < 160)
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
            metrics.isCompactWidth -> 14f
            metrics.isExtraWide -> 18.5f
            metrics.isWideWidth -> 17f
            else -> 15.5f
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

    /** Заголовок для списковых виджетов с отображением активного таймера пары/перемены. */
    fun bindListHeader(
        rv: RemoteViews,
        headerId: Int,
        mode: String,
        snapshot: WSnapshot?,
        compact: Boolean = false
    ) {
        val now = System.currentTimeMillis()
        val status = snapshot?.resolveStatus(now)
        val badge = when (status?.phase) {
            WDayPhase.IN_LESSON -> {
                val left = WidgetText.durationHm(status.currentLesson!!.endMs - now)
                "До конца $left"
            }
            WDayPhase.ON_BREAK -> {
                val left = WidgetText.durationHm(status.nextLesson!!.startMs - now)
                "Перемена $left"
            }
            else -> if (!compact) snapshot?.group.orEmpty() else ""
        }

        val title = when (mode) {
            ListModes.TODAY -> {
                val pattern = if (compact || status?.phase == WDayPhase.IN_LESSON || status?.phase == WDayPhase.ON_BREAK) {
                    "EEE, d MMM"
                } else {
                    "EEEE, d MMMM"
                }
                val fmt = SimpleDateFormat(pattern, Locale("ru")).apply {
                    timeZone = WidgetText.collegeTz
                }
                val dateText = fmt.format(Date(now)).replaceFirstChar { it.uppercase(Locale("ru")) }
                dateText
            }
            else -> if (compact || badge.isNotEmpty()) "Ближайшие" else "Ближайшие занятия"
        }
        rv.setTextViewText(headerId, if (compact && badge.isNotEmpty()) "$title · $badge" else title)
        setTextOrGone(rv, R.id.widget_badge, badge, forceHide = compact)
    }
}

object ListModes {
    const val TODAY = "today"
    const val UPCOMING = "upcoming"
}
