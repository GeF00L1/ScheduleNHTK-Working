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

/** Снапшот данных расписания для системных виджетов. */
data class WSnapshot(
    val group: String?,
    val fullName: String?,
    val lastSyncMs: Long,
    val today: List<WLesson>,
    val upcoming: List<WLesson>
) {
    /** Занятие, идущее прямо сейчас. */
    fun currentLesson(nowMs: Long): WLesson? =
        today.firstOrNull { nowMs >= it.startMs && nowMs < it.endMs }

    /** Следующее предстоящее занятие (сегодня или позже). */
    fun nextLesson(nowMs: Long): WLesson? {
        val inToday = today.firstOrNull { it.startMs > nowMs }
        if (inToday != null) return inToday
        return upcoming.firstOrNull { it.startMs > nowMs }
    }

    /** Ближайшие N занятий (без дублей по времени начала). */
    fun nextLessons(nowMs: Long, count: Int): List<WLesson> =
        (today + upcoming)
            .distinctBy { it.startMs }
            .filter { it.startMs > nowMs }
            .sortedBy { it.startMs }
            .take(count)

    /** Следующая граница занятия (начало ближайшего или конец текущего). */
    fun nextBoundaryMs(nowMs: Long): Long? {
        val boundaries = mutableListOf<Long>()
        currentLesson(nowMs)?.let { boundaries.add(it.endMs) }
        nextLesson(nowMs)?.let { boundaries.add(it.startMs) }
        return boundaries.filter { it > nowMs }.minOrNull()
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

/** Форматирование времени (пояс колледжа Asia/Novosibirsk) и обратного отсчёта. */
object WidgetText {
    val collegeTz: TimeZone = TimeZone.getTimeZone("Asia/Novosibirsk")

    fun hhmm(ms: Long): String {
        val cal = Calendar.getInstance(collegeTz)
        cal.timeInMillis = ms
        val h = cal.get(Calendar.HOUR_OF_DAY)
        val m = cal.get(Calendar.MINUTE)
        return String.format(Locale.US, "%02d:%02d", h, m)
    }

    fun timeRange(lesson: WLesson): String = "${hhmm(lesson.startMs)}–${hhmm(lesson.endMs)}"

    fun timeUntilText(nowMs: Long, startMs: Long): String {
        val diff = startMs - nowMs
        if (diff <= 0) return "уже началось"
        val minutes = diff / 60000
        if (minutes < 1) return "меньше минуты"
        if (minutes < 60) return "через $minutes мин"
        val hours = minutes / 60
        val rest = minutes % 60
        if (hours < 24) {
            return if (rest == 0L) "через $hours ч" else "через $hours ч $rest мин"
        }
        val days = hours / 24
        return if (days == 1L) "через день" else "через $days дн."
    }
}
