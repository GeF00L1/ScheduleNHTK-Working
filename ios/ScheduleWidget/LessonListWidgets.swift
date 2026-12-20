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

    @Environment(\.colorScheme) private var scheme
    private var palette: WidgetPalette { WidgetPalette(dark: scheme == .dark) }

    var body: some View {
        let isLarge = family == .systemLarge

        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(entry.mode == "today" ? todayTitle() : "Ближайшие занятия")
                    .font(.system(size: isLarge ? 16 : 14, weight: .bold))
                    .foregroundColor(palette.accent)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if let badge = activeTimerBadge() {
                    Text(badge)
                        .font(.system(size: isLarge ? 13.5 : 12.5, weight: .bold))
                        .foregroundColor(palette.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(palette.subtle))
                }
            }
            .padding(.bottom, 6)

            if entry.isEmptySnapshot {
                Spacer(minLength: 0)
                Text("Нет данных · откройте приложение")
                    .font(.system(size: 14.5))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                Spacer(minLength: 0)
            } else if entry.lessons.isEmpty {
                Spacer(minLength: 0)
                Text("Занятий нет")
                    .font(.system(size: 16.5, weight: .semibold))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .center)
                Spacer(minLength: 0)
            } else {
                GeometryReader { bounds in
                    let count = min(isLarge ? 6 : 3, max(1, Int(bounds.size.height / 34)))
                    VStack(spacing: 4) {
                        ForEach(Array(entry.lessons.prefix(count)), id: \.id) { lesson in
                            let active = lesson.startDate <= entry.date && entry.date < lesson.endDate
                            VStack(alignment: .leading, spacing: 1) {
                                Text(lessonHeader(lesson))
                                    .font(.system(size: isLarge ? 13 : 11, weight: .semibold))
                                    .foregroundColor(palette.accent)
                                Text(lesson.subject)
                                    .font(.system(size: isLarge ? 15 : 13, weight: .bold))
                                    .foregroundColor(.primary)
                            }
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .padding(.horizontal, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .frame(height: bounds.size.height / CGFloat(count) - 4)
                            .background(RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(active ? palette.subtle : palette.elevated))
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .nhtkCardPadding(isSmall: false)
        .nhtkWidgetBackground(palette.surface)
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
