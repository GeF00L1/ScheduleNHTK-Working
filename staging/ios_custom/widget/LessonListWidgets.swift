import SwiftUI
import WidgetKit

// MARK: - Списковые виджеты: «Сегодня» и «Ближайшие занятия»

struct LessonListEntry: TimelineEntry {
    let date: Date
    let lessons: [SharedLesson]
    let mode: String
    let isEmptySnapshot: Bool
    let phase: WidgetDayPhase
}

struct LessonListProvider: TimelineProvider {
    let mode: String // "today" | "upcoming"

    func placeholder(in context: Context) -> LessonListEntry {
        LessonListEntry(date: Date(), lessons: [], mode: mode, isEmptySnapshot: true, phase: .none)
    }

    func getSnapshot(in context: Context, completion: @escaping (LessonListEntry) -> Void) {
        completion(entryFor(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LessonListEntry>) -> Void) {
        let now = Date()
        var points: [Date] = [now]
        if let snapshot = SharedSnapshot.load() {
            for step in 1...12 {
                points.append(now.addingTimeInterval(Double(step * 300)))
            }
            for lesson in snapshot.today + snapshot.upcoming {
                if lesson.startDate > now, lesson.startDate < now.addingTimeInterval(43200) {
                    points.append(lesson.startDate)
                }
                if lesson.endDate > now, lesson.endDate < now.addingTimeInterval(43200) {
                    points.append(lesson.endDate)
                }
            }
        }
        let uniqueDates = Array(Set(points.map { Int64($0.timeIntervalSince1970) }))
            .sorted()
            .prefix(28)
            .map { Date(timeIntervalSince1970: TimeInterval($0)) }

        let entries = uniqueDates.map { entryFor(date: $0) }
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now.addingTimeInterval(1800)
        completion(Timeline(entries: entries, policy: .after(next)))
    }

    private func entryFor(date: Date) -> LessonListEntry {
        guard let snapshot = SharedSnapshot.load() else {
            return LessonListEntry(date: date, lessons: [], mode: mode, isEmptySnapshot: true, phase: .none)
        }
        let lessons: [SharedLesson]
        if mode == "today" {
            lessons = snapshot.effectiveTodayLessons(at: date)
        } else {
            lessons = snapshot.nextLessons(now: date, count: 8)
        }
        return LessonListEntry(
            date: date,
            lessons: lessons,
            mode: mode,
            isEmptySnapshot: false,
            phase: snapshot.resolvePhase(at: date)
        )
    }
}

struct LessonListView: View {
    var entry: LessonListProvider.Entry

    @Environment(\.widgetFamily) private var family

    private let bgColor = Color(red: 0.031, green: 0.035, blue: 0.039) // #08090A
    private let secondaryColor = Color(red: 0.541, green: 0.561, blue: 0.596) // #8A8F98
    private let accentColor = Color(red: 0.369, green: 0.416, blue: 0.824) // #5E6AD2
    private let amberColor = Color(red: 0.898, green: 0.600, blue: 0.243) // #E5993E

    var body: some View {
        let isLarge = family == .systemLarge

        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(entry.mode == "today" ? todayTitle() : "Ближайшие занятия")
                    .font(.system(size: isLarge ? 16 : 14, weight: .bold))
                    .foregroundColor(secondaryColor)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if let badge = activeTimerBadge() {
                    Text(badge)
                        .font(.system(size: isLarge ? 13.5 : 12.5, weight: .bold))
                        .foregroundColor(amberColor)
                        .lineLimit(1)
                }
            }
            .padding(.bottom, 6)

            if entry.isEmptySnapshot {
                Spacer(minLength: 0)
                Text("Нет данных · откройте приложение")
                    .font(.system(size: 14.5))
                    .foregroundColor(secondaryColor)
                    .frame(maxWidth: .infinity, alignment: .center)
                Spacer(minLength: 0)
            } else if entry.lessons.isEmpty {
                Spacer(minLength: 0)
                Text("Занятий нет")
                    .font(.system(size: 16.5, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .center)
                Spacer(minLength: 0)
            } else {
                ForEach(Array(entry.lessons.prefix(isLarge ? 6 : 3).enumerated()), id: \.element.id) { _, lesson in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lessonHeader(lesson))
                            .font(.system(size: isLarge ? 14 : 13, weight: .bold))
                            .foregroundColor(accentColor)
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .nhtkCardPadding(isSmall: false)
        .nhtkWidgetBackground(bgColor)
        .widgetURL(URL(string: "nhtk-schedule://open"))
    }

    private func activeTimerBadge() -> String? {
        switch entry.phase {
        case .inLesson(let current, _):
            return "конец: \(WidgetTimeFormat.durationHm(current.endDate.timeIntervalSince(entry.date)))"
        case .onBreak(_, let next):
            return "перемена: \(WidgetTimeFormat.durationHm(next.startDate.timeIntervalSince(entry.date)))"
        default:
            return nil
        }
    }

    private func lessonHeader(_ lesson: SharedLesson) -> String {
        var text = WidgetTimeFormat.timeRange(lesson)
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
        fmt.timeZone = WidgetTimeFormat.collegeTimeZone
        fmt.dateFormat = "d MMM"
        fmt.locale = Locale(identifier: "ru_RU")
        return fmt.string(from: lesson.startDate)
    }

    private func todayTitle() -> String {
        let fmt = DateFormatter()
        fmt.timeZone = WidgetTimeFormat.collegeTimeZone
        fmt.dateFormat = "EEE, d MMM"
        fmt.locale = Locale(identifier: "ru_RU")
        let s = fmt.string(from: entry.date)
        return s.prefix(1).uppercased() + s.dropFirst()
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodayWidget", provider: LessonListProvider(mode: "today")) { entry in
            LessonListView(entry: entry)
        }
        .configurationDisplayName("Расписание на сегодня")
        .description("Все занятия на текущий день и таймер пары/перемены")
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
