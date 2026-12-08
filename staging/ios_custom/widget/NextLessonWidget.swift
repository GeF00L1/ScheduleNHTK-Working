import WidgetKit
import SwiftUI

// Времена отображаются в часовом поясе колледжа (Asia/Novosibirsk),
// т.к. метки времени в снапшоте — абсолютные, а Date отображается
// в локальном поясе устройства. Для студентов колледжа это совпадает.

private let collegeTimeZone = TimeZone(identifier: "Asia/Novosibirsk") ?? .current

private func hhmm(_ date: Date) -> String {
    let fmt = DateFormatter()
    fmt.timeZone = collegeTimeZone
    fmt.dateFormat = "HH:mm"
    return fmt.string(from: date)
}

private func timeRange(_ lesson: SharedLesson) -> String {
    "\(hhmm(lesson.startDate))–\(hhmm(lesson.endDate))"
}

// MARK: - «Следующая пара»

struct NextLessonEntry: TimelineEntry {
    let date: Date
    let lesson: SharedLesson?
    let isCurrent: Bool
}

struct NextLessonProvider: TimelineProvider {
    func placeholder(in context: Context) -> NextLessonEntry {
        NextLessonEntry(date: Date(), lesson: nil, isCurrent: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (NextLessonEntry) -> Void) {
        completion(entryForNow())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NextLessonEntry>) -> Void) {
        var entries: [NextLessonEntry] = [entryForNow()]
        // Точки переключения на границах занятий в ближайшие сутки
        if let snapshot = SharedSnapshot.load() {
            let now = Date()
            var boundaries: [Date] = []
            for lesson in snapshot.today + snapshot.upcoming {
                if lesson.startDate > now, lesson.startDate < now.addingTimeInterval(86400) {
                    boundaries.append(lesson.startDate)
                }
                if lesson.endDate > now, lesson.endDate < now.addingTimeInterval(86400) {
                    boundaries.append(lesson.endDate)
                }
            }
            boundaries = Array(Set(boundaries.map { $0.timeIntervalSince1970 }))
                .sorted()
                .prefix(20)
                .map { Date(timeIntervalSince1970: $0) }
            for b in boundaries {
                entries.append(entryForNow(at: b))
            }
        }
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: Date())!
        completion(Timeline(entries: entries, policy: .after(nextRefresh)))
    }

    private func entryForNow(at date: Date = Date()) -> NextLessonEntry {
        guard let snapshot = SharedSnapshot.load() else {
            return NextLessonEntry(date: date, lesson: nil, isCurrent: false)
        }
        if let current = snapshot.current(now: date) {
            return NextLessonEntry(date: date, lesson: current, isCurrent: true)
        }
        return NextLessonEntry(date: date, lesson: snapshot.next(now: date), isCurrent: false)
    }
}

struct NextLessonWidgetView: View {
    var entry: NextLessonProvider.Entry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        ZStack {
            ContainerRelativeShape()
                .fill(Color(red: 0.07, green: 0.08, blue: 0.10))
            if let lesson = entry.lesson {
                let isSmall = family == .systemSmall
                VStack(alignment: .leading, spacing: isSmall ? 4 : 6) {
                    Text(entry.isCurrent ? "Идёт сейчас" : "Следующая пара")
                        .font(.system(size: isSmall ? 12 : 14, weight: .bold))
                        .foregroundColor(Color(red: 0.66, green: 0.71, blue: 0.75))
                    Text(lesson.subject)
                        .font(.system(size: isSmall ? 16 : 19, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(isSmall ? 2 : 3)
                    Text(timeRange(lesson))
                        .font(.system(size: isSmall ? 14 : 16, weight: .bold))
                        .foregroundColor(Color(red: 0.48, green: 0.86, blue: 0.89))
                    if !lesson.rooms.isEmpty {
                        Text("Ауд. " + lesson.rooms.joined(separator: ", "))
                            .font(.system(size: isSmall ? 13 : 15, weight: .medium))
                            .foregroundColor(Color(red: 0.66, green: 0.71, blue: 0.75))
                    }
                    if !isSmall && !lesson.teachers.isEmpty {
                        Text(lesson.teachers.joined(separator: ", "))
                            .font(.system(size: 14))
                            .foregroundColor(Color(red: 0.66, green: 0.71, blue: 0.75))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    if entry.isCurrent {
                        Text("до \(hhmm(lesson.endDate))")
                            .font(.system(size: isSmall ? 14 : 16, weight: .bold))
                            .foregroundColor(Color(red: 1.0, green: 0.76, blue: 0.30))
                    } else {
                        Text(timerInterval: Date()...lesson.startDate, countsDown: true)
                            .font(.system(size: isSmall ? 14 : 16, weight: .bold, design: .monospaced))
                            .foregroundColor(Color(red: 1.0, green: 0.76, blue: 0.30))
                            .multilineTextAlignment(.leading)
                    }
                }
                .padding(isSmall ? 12 : 15)
            } else {
                VStack(spacing: 6) {
                    Text("Нет данных")
                        .font(.headline)
                        .foregroundColor(.white)
                    Text("Откройте приложение для синхронизации")
                        .font(.caption2)
                        .foregroundColor(Color(red: 0.66, green: 0.71, blue: 0.75))
                }
            }
        }
        .widgetURL(URL(string: "nhtk-schedule://open"))
    }
}

struct NextLessonWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextLessonWidget", provider: NextLessonProvider()) { entry in
            NextLessonWidgetView(entry: entry)
        }
        .configurationDisplayName("Следующая пара")
        .description("Следующее занятие с обратным отсчётом")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - «Текущая пара»

struct CurrentLessonProvider: TimelineProvider {
    func placeholder(in context: Context) -> NextLessonEntry {
        NextLessonEntry(date: Date(), lesson: nil, isCurrent: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (NextLessonEntry) -> Void) {
        completion(entryForNow())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NextLessonEntry>) -> Void) {
        let snapshot = SharedSnapshot.load()
        let now = Date()
        var entries: [NextLessonEntry] = [entryForNow()]
        if let current = snapshot?.current(now: now) {
            entries.append(NextLessonEntry(date: current.endDate, lesson: snapshot?.next(now: now), isCurrent: false))
        }
        completion(Timeline(entries: entries, policy: .after(Calendar.current.date(byAdding: .minute, value: 30, to: Date())!)))
    }

    private func entryForNow(at date: Date = Date()) -> NextLessonEntry {
        guard let snapshot = SharedSnapshot.load() else {
            return NextLessonEntry(date: date, lesson: nil, isCurrent: false)
        }
        if let current = snapshot.current(now: date) {
            return NextLessonEntry(date: date, lesson: current, isCurrent: true)
        }
        return NextLessonEntry(date: date, lesson: snapshot.next(now: date), isCurrent: false)
    }
}

struct CurrentLessonWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CurrentLessonWidget", provider: CurrentLessonProvider()) { entry in
            NextLessonWidgetView(entry: entry)
        }
        .configurationDisplayName("Текущая пара")
        .description("Занятие, которое идёт сейчас, или ближайшая пара")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
