import WidgetKit
import SwiftUI

// MARK: - Списковые виджеты: «Сегодня» и «Ближайшие занятия»

struct LessonListEntry: TimelineEntry {
    let date: Date
    let lessons: [SharedLesson]
    let mode: String
    let isEmptySnapshot: Bool
}

struct LessonListProvider: TimelineProvider {
    let mode: String // "today" | "upcoming"

    func placeholder(in context: Context) -> LessonListEntry {
        LessonListEntry(date: Date(), lessons: [], mode: mode, isEmptySnapshot: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (LessonListEntry) -> Void) {
        completion(entryForNow())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LessonListEntry>) -> Void) {
        let entry = entryForNow()
        // Обновляем раз в час или на границе дня
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func entryForNow() -> LessonListEntry {
        guard let snapshot = SharedSnapshot.load() else {
            return LessonListEntry(date: Date(), lessons: [], mode: mode, isEmptySnapshot: true)
        }
        let now = Date()
        let lessons: [SharedLesson]
        if mode == "today" {
            lessons = snapshot.today
        } else {
            lessons = Array(snapshot.nextLessons(now: now, count: 8))
        }
        return LessonListEntry(date: now, lessons: lessons, mode: mode, isEmptySnapshot: false)
    }
}

struct LessonListView: View {
    var entry: LessonListProvider.Entry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        let isLarge = family == .systemLarge
        ZStack {
            ContainerRelativeShape()
                .fill(Color(red: 0.07, green: 0.08, blue: 0.10))
            VStack(alignment: .leading, spacing: 0) {
                Text(entry.mode == "today" ? todayTitle() : "Ближайшие занятия")
                    .font(.system(size: isLarge ? 16 : 14, weight: .bold))
                    .foregroundColor(Color(red: 0.66, green: 0.71, blue: 0.75))
                    .padding(.bottom, 6)
                if entry.isEmptySnapshot {
                    Spacer(minLength: 0)
                    Text("Нет данных · откройте приложение")
                        .font(.system(size: 14))
                        .foregroundColor(Color(red: 0.66, green: 0.71, blue: 0.75))
                        .frame(maxWidth: .infinity, alignment: .center)
                    Spacer(minLength: 0)
                } else if entry.lessons.isEmpty {
                    Spacer(minLength: 0)
                    Text("Занятий нет")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .center)
                    Spacer(minLength: 0)
                } else {
                    ForEach(Array(entry.lessons.prefix(isLarge ? 6 : 3).enumerated()), id: \.element.id) { _, lesson in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lessonHeader(lesson))
                                .font(.system(size: isLarge ? 14 : 13, weight: .bold))
                                .foregroundColor(Color(red: 0.48, green: 0.86, blue: 0.89))
                                .lineLimit(1)
                            Text(lesson.subject)
                                .font(.system(size: isLarge ? 16 : 14.5, weight: .semibold))
                                .foregroundColor(.white)
                                .lineLimit(2)
                        }
                        .padding(.vertical, 3)
                    }
                    Spacer(minLength: 0)
                }
            }
            .padding(14)
        }
        .widgetURL(URL(string: "nhtk-schedule://open"))
    }

    private func lessonHeader(_ lesson: SharedLesson) -> String {
        var text = timeRangeShort(lesson)
        if entry.mode != "today" {
            text = dayPrefix(lesson) + " · " + text
        }
        if !lesson.rooms.isEmpty {
            text += " · ауд. " + lesson.rooms.joined(separator: ", ")
        }
        return text
    }

    private func dayPrefix(_ lesson: SharedLesson) -> String {
        let fmt = DateFormatter()
        fmt.timeZone = collegeTimeZone
        fmt.dateFormat = "d MMM"
        fmt.locale = Locale(identifier: "ru_RU")
        return fmt.string(from: lesson.startDate)
    }

    private func timeRangeShort(_ lesson: SharedLesson) -> String {
        "\(hhmm(lesson.startDate))–\(hhmm(lesson.endDate))"
    }

    private func todayTitle() -> String {
        let fmt = DateFormatter()
        fmt.timeZone = collegeTimeZone
        fmt.dateFormat = "EEEE, d MMMM"
        fmt.locale = Locale(identifier: "ru_RU")
        let s = fmt.string(from: Date())
        return s.prefix(1).uppercased() + s.dropFirst()
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodayWidget", provider: LessonListProvider(mode: "today")) { entry in
            LessonListView(entry: entry)
        }
        .configurationDisplayName("Расписание на сегодня")
        .description("Все занятия на текущий день")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct UpcomingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "UpcomingWidget", provider: LessonListProvider(mode: "upcoming")) { entry in
            LessonListView(entry: entry)
        }
        .configurationDisplayName("Ближайшие занятия")
        .description("Несколько ближайших занятий")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
