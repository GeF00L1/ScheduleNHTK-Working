package ru.nhtk.nhtk_schedule.widget

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone

/** Одно занятие в снапшоте для виджетов. */
data class WLesson(
    val startMs: Long,
    val endMs: Long,
    val pair: Int?,
    val subject: String,
    val time: String?,
    val rooms: List<String>,
    val teachers: List<String>,
    val marks: List<String>
)

/** Состояние расписания на текущий момент (идёт пара / перемена / до пар / другой день / пусто). */
enum class WDayPhase {
    IN_LESSON,
    ON_BREAK,
    BEFORE_TODAY_LESSONS,
    FUTURE_DAY_LESSON,
    NONE
}

data class WActiveStatus(
    val phase: WDayPhase,
    val currentLesson: WLesson? = null,
    val previousTodayLesson: WLesson? = null,
    val nextLesson: WLesson? = null
) {
    /** Момент окончания текущего события (пары или перемены или ожидания начала). */
    val countdownTargetMs: Long?
        get() = when (phase) {
            WDayPhase.IN_LESSON -> currentLesson?.endMs
            WDayPhase.ON_BREAK,
            WDayPhase.BEFORE_TODAY_LESSONS,
            WDayPhase.FUTURE_DAY_LESSON -> nextLesson?.startMs
            WDayPhase.NONE -> null
        }
}

/** Снапшот данных расписания для системных виджетов. */
data class WSnapshot(
    val group: String?,
    val fullName: String?,
    val lastSyncMs: Long,
    val today: List<WLesson>,
    val upcoming: List<WLesson>
) {
    /** Занятия, относящиеся именно к сегодняшнему календарному дню в поясе колледжа. */
    fun effectiveTodayLessons(nowMs: Long): List<WLesson> {
        val todayKey = WidgetText.dayKey(nowMs)
        val all = (today + upcoming)
            .filter { WidgetText.dayKey(it.startMs) == todayKey }
            .distinctBy { "${it.startMs}_${it.endMs}_${it.subject}" }
            .sortedWith(compareBy<WLesson> { it.startMs }.thenBy { it.endMs })
        return all
    }

    /** Занятие, идущее прямо сейчас. */
    fun currentLesson(nowMs: Long): WLesson? =
        effectiveTodayLessons(nowMs)
            .filter { nowMs >= it.startMs && nowMs < it.endMs }
            .maxByOrNull { it.endMs }

    /** Вычисляет фазу дня (пара / перемена между парами / до пар / другой день). */
    fun resolveStatus(nowMs: Long): WActiveStatus {
        val todayList = effectiveTodayLessons(nowMs)
        val current = todayList
            .filter { nowMs >= it.startMs && nowMs < it.endMs }
            .maxByOrNull { it.endMs }

        if (current != null) {
            val afterCurrent = todayList.firstOrNull { it.startMs >= current.endMs }
            return WActiveStatus(
                phase = WDayPhase.IN_LESSON,
                currentLesson = current,
                nextLesson = afterCurrent
            )
        }

        val lastEndedToday = todayList
            .filter { it.endMs <= nowMs }
            .maxByOrNull { it.endMs }
        val nextToday = todayList
            .filter { it.startMs > nowMs }
            .minByOrNull { it.startMs }

        if (lastEndedToday != null && nextToday != null) {
            return WActiveStatus(
                phase = WDayPhase.ON_BREAK,
                previousTodayLesson = lastEndedToday,
                nextLesson = nextToday
            )
        }

        if (nextToday != null) {
            return WActiveStatus(
                phase = WDayPhase.BEFORE_TODAY_LESSONS,
                nextLesson = nextToday
            )
        }

        val future = (today + upcoming)
            .filter { it.startMs > nowMs }
            .minByOrNull { it.startMs }
        if (future != null) {
            return WActiveStatus(
                phase = WDayPhase.FUTURE_DAY_LESSON,
                previousTodayLesson = lastEndedToday,
                nextLesson = future
            )
        }

        return WActiveStatus(
            phase = WDayPhase.NONE,
            previousTodayLesson = lastEndedToday
        )
    }

    /** Следующее предстоящее занятие (сегодня или позже). */
    fun nextLesson(nowMs: Long): WLesson? {
        val inToday = effectiveTodayLessons(nowMs).firstOrNull { it.startMs > nowMs }
        if (inToday != null) return inToday
        return upcoming.filter { it.startMs > nowMs }.minByOrNull { it.startMs }
    }

    /** Ближайшие N занятий (без дублей по времени начала и предмету). */
    fun nextLessons(nowMs: Long, count: Int): List<WLesson> =
        (today + upcoming)
            .distinctBy { "${it.startMs}_${it.subject}" }
            .filter { it.startMs > nowMs }
            .sortedBy { it.startMs }
            .take(count)

    /** Следующая граница занятия (начало ближайшего или конец текущего). */
    fun nextBoundaryMs(nowMs: Long): Long? {
        val status = resolveStatus(nowMs)
        return status.countdownTargetMs?.takeIf { it > nowMs }
    }

    companion object {
        const val FILE_NAME = "widget_snapshot.json"

        fun load(context: Context): WSnapshot? {
            val file = File(context.filesDir, FILE_NAME)
            if (!file.exists()) return null
            return try {
                parse(file.readText())
            } catch (_: Exception) {
                null
            }
        }

        fun parse(text: String): WSnapshot? = try {
            val root = JSONObject(text)
            val today = parseLessons(root.optJSONArray("today"))
            val upcoming = parseLessons(root.optJSONArray("upcoming"))
            WSnapshot(
                group = root.optString("group", "").ifEmpty { null },
                fullName = root.optString("fullName", "").ifEmpty { null },
                lastSyncMs = root.optLong("lastSyncMs", 0L),
                today = today,
                upcoming = upcoming
            )
        } catch (_: Exception) {
            null
        }

        private fun parseLessons(array: JSONArray?): List<WLesson> {
            if (array == null) return emptyList()
            val result = mutableListOf<WLesson>()
            for (i in 0 until array.length()) {
                val o = array.optJSONObject(i) ?: continue
                result.add(
                    WLesson(
                        startMs = o.optLong("s", 0L),
                        endMs = o.optLong("e", 0L),
                        pair = if (o.isNull("p")) null else o.optInt("p"),
                        subject = o.optString("sub", ""),
                        time = o.optString("time", "").ifEmpty { null },
                        rooms = o.optJSONArray("rooms")?.toStringList() ?: emptyList(),
                        teachers = o.optJSONArray("teachers")?.toStringList() ?: emptyList(),
                        marks = o.optJSONArray("marks")?.toStringList() ?: emptyList()
                    )
                )
            }
            return result
        }

        private fun JSONArray.toStringList(): List<String> {
            val list = mutableListOf<String>()
            for (i in 0 until length()) {
                val s = optString(i, "")
                if (s.isNotEmpty()) list.add(s)
            }
            return list
        }
    }
}

/** Форматирование времени (пояс колледжа Asia/Novosibirsk) и таймеров в часах и минутах. */
object WidgetText {
    val collegeTz: TimeZone = TimeZone.getTimeZone("Asia/Novosibirsk")

    fun dayKey(ms: Long): String {
        val cal = Calendar.getInstance(collegeTz)
        cal.timeInMillis = ms
        val y = cal.get(Calendar.YEAR)
        val m = cal.get(Calendar.MONTH) + 1
        val d = cal.get(Calendar.DAY_OF_MONTH)
        return String.format(Locale.US, "%04d-%02d-%02d", y, m, d)
    }

    fun hhmm(ms: Long): String {
        val cal = Calendar.getInstance(collegeTz)
        cal.timeInMillis = ms
        val h = cal.get(Calendar.HOUR_OF_DAY)
        val m = cal.get(Calendar.MINUTE)
        return String.format(Locale.US, "%02d:%02d", h, m)
    }

    fun timeRange(lesson: WLesson): String = "${hhmm(lesson.startMs)}–${hhmm(lesson.endMs)}"

    /** Форматирует длительность в часах и минутах («1 ч 15 мин», «8 мин», «меньше 1 мин»). */
    fun durationHm(diffMs: Long): String {
        if (diffMs <= 0L) return "меньше 1 мин"
        if (diffMs < 60_000L) return "меньше 1 мин"
        val roundedMinutes = (diffMs + 59_999L) / 60_000L
        if (roundedMinutes < 60L) {
            return "$roundedMinutes мин"
        }
        val hours = roundedMinutes / 60L
        val rest = roundedMinutes % 60L
        if (hours < 24L) {
            return if (rest == 0L) "$hours ч" else "$hours ч $rest мин"
        }
        val days = hours / 24L
        val remH = hours % 24L
        return if (remH == 0L) {
            if (days == 1L) "1 день" else "$days дн."
        } else {
            "$days дн. $remH ч"
        }
    }

    fun timeUntilText(nowMs: Long, startMs: Long): String {
        val diff = startMs - nowMs
        if (diff <= 0) return "уже началось"
        return "через ${durationHm(diff)}"
    }
}
