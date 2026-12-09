import SwiftUI
import WidgetKit

// MARK: - Таймлайн одиночных виджетов («Следующая пара» и «Текущая пара»)

struct SingleLessonEntry: TimelineEntry {
    let date: Date
    let snapshotExists: Bool
    let group: String?
    let phase: WidgetDayPhase
}

struct SingleLessonProvider: TimelineProvider {
    func placeholder(in context: Context) -> SingleLessonEntry {
        SingleLessonEntry(date: Date(), snapshotExists: false, group: nil, phase: .none)
    }

    func getSnapshot(in context: Context, completion: @escaping (SingleLessonEntry) -> Void) {
        completion(entryFor(date: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SingleLessonEntry>) -> Void) {
        let now = Date()
        var points: [Date] = [now]

        if let snapshot = SharedSnapshot.load() {
            // Каждые 5 минут в ближайшие 2 часа (для обновления подписи «1 ч 15 мин»)
            for step in 1...24 {
                points.append(now.addingTimeInterval(Double(step * 300)))
            }
            // Плюс точные границы начала и окончания всех пар (переход пара ↔ перемена секунда в секунду)
            for lesson in snapshot.today + snapshot.upcoming {
                if lesson.startDate > now, lesson.startDate < now.addingTimeInterval(86400) {
                    points.append(lesson.startDate)
                }
                if lesson.endDate > now, lesson.endDate < now.addingTimeInterval(86400) {
                    points.append(lesson.endDate)
                }
            }
        }

        let uniqueDates = Array(Set(points.map { Int64($0.timeIntervalSince1970) }))
            .sorted()
            .prefix(48)
            .map { Date(timeIntervalSince1970: TimeInterval($0)) }

        let entries = uniqueDates.map { entryFor(date: $0) }
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 20, to: now) ?? now.addingTimeInterval(1200)
        completion(Timeline(entries: entries, policy: .after(nextRefresh)))
    }

    private func entryFor(date: Date) -> SingleLessonEntry {
        guard let snapshot = SharedSnapshot.load() else {
            return SingleLessonEntry(date: date, snapshotExists: false, group: nil, phase: .none)
        }
        return SingleLessonEntry(
            date: date,
            snapshotExists: true,
            group: snapshot.group,
            phase: snapshot.resolvePhase(at: date)
        )
    }
}

struct SingleLessonWidgetView: View {
    var entry: SingleLessonEntry
    var isCurrentWidget: Bool

    @Environment(\.widgetFamily) private var family

    private let bgColor = Color(red: 0.031, green: 0.035, blue: 0.039) // #08090A
    private let secondaryColor = Color(red: 0.541, green: 0.561, blue: 0.596) // #8A8F98
    private let accentColor = Color(red: 0.369, green: 0.416, blue: 0.824) // #5E6AD2
    private let amberColor = Color(red: 0.898, green: 0.600, blue: 0.243) // #E5993E

    var body: some View {
        let isSmall = family == .systemSmall
        let groupSuffix = (!isSmall && entry.group != nil) ? " · \(entry.group!)" : ""

        Group {
            if !entry.snapshotExists {
                VStack(alignment: .leading, spacing: 6) {
                    Text(isCurrentWidget ? "Текущая пара" : "Расписание НХТК")
                        .font(.system(size: isSmall ? 12.5 : 14, weight: .bold))
                        .foregroundColor(secondaryColor)
                    Text("Нет данных")
                        .font(.system(size: isSmall ? 17 : 20, weight: .bold))
                        .foregroundColor(.white)
                    Text("Откройте приложение для синхронизации")
                        .font(.system(size: isSmall ? 13 : 14.5))
                        .foregroundColor(secondaryColor)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .nhtkCardPadding(isSmall: isSmall)
            } else {
                switch entry.phase {
                case .inLesson(let current, _):
                    lessonCard(
                        header: "Идёт пара\(groupSuffix)",
                        subject: current.subject,
                        lesson: current,
                        timerPrefix: isSmall ? "До конца:" : "Конец пары через \(WidgetTimeFormat.durationHm(current.endDate.timeIntervalSince(entry.date)))",
                        targetDate: current.endDate,
                        showLiveTimer: true,
                        isSmall: isSmall
                    )

                case .onBreak(let prev, let next):
                    let breakRange = "\(WidgetTimeFormat.hhmm(prev.endDate))–\(WidgetTimeFormat.hhmm(next.startDate))"
                    lessonCard(
                        header: isSmall ? "Сейчас перемена" : "Перемена (\(breakRange))\(groupSuffix)",
                        subject: "Далее: \(next.subject)",
                        lesson: next,
                        timerPrefix: isSmall ? "Перемена:" : "Перемена ещё \(WidgetTimeFormat.durationHm(next.startDate.timeIntervalSince(entry.date)))",
                        targetDate: next.startDate,
                        showLiveTimer: true,
                        isSmall: isSmall
                    )

                case .beforeTodayLessons(let next):
                    lessonCard(
                        header: (isCurrentWidget ? "Ближайшая пара" : "Следующая пара") + groupSuffix,
                        subject: next.subject,
                        lesson: next,
                        timerPrefix: isSmall ? "Через:" : "Начнётся через \(WidgetTimeFormat.durationHm(next.startDate.timeIntervalSince(entry.date)))",
                        targetDate: next.startDate,
                        showLiveTimer: true,
                        isSmall: isSmall
                    )

                case .futureDayLesson(let next):
                    lessonCard(
                        header: "Следующая пара\(groupSuffix)",
                        subject: next.subject,
                        lesson: next,
                        timerPrefix: "Через \(WidgetTimeFormat.durationHm(next.startDate.timeIntervalSince(entry.date)))",
                        targetDate: next.startDate,
                        showLiveTimer: false,
                        isSmall: isSmall
                    )

                case .none:
                    VStack(alignment: .leading, spacing: 6) {
                        Text((isCurrentWidget ? "Текущая пара" : "Расписание НХТК") + groupSuffix)
                            .font(.system(size: isSmall ? 12.5 : 14, weight: .bold))
                            .foregroundColor(secondaryColor)
                            .lineLimit(1)
                        Text("Занятий больше нет")
                            .font(.system(size: isSmall ? 17 : 20, weight: .bold))
                            .foregroundColor(.white)
                        Text("На сегодня пар не запланировано")
                            .font(.system(size: isSmall ? 13 : 14.5))
                            .foregroundColor(secondaryColor)
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .nhtkCardPadding(isSmall: isSmall)
                }
            }
        }
        .nhtkWidgetBackground(bgColor)
        .widgetURL(URL(string: "nhtk-schedule://open"))
    }

    @ViewBuilder
    private func lessonCard(
        header: String,
        subject: String,
        lesson: SharedLesson,
        timerPrefix: String,
        targetDate: Date,
        showLiveTimer: Bool,
        isSmall: Bool
    ) -> some View {
        let safeEnd = max(entry.date, targetDate)
        VStack(alignment: .leading, spacing: isSmall ? 3 : 5) {
            Text(header)
                .font(.system(size: isSmall ? 12.5 : 14, weight: .bold))
                .foregroundColor(secondaryColor)
                .lineLimit(1)

            Text(subject)
                .font(.system(size: isSmall ? 15.5 : 18.5, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(isSmall ? 2 : 3)

            Text(WidgetTimeFormat.timeRange(lesson))
                .font(.system(size: isSmall ? 13.5 : 15.5, weight: .bold))
                .foregroundColor(accentColor)
                .lineLimit(1)

            if !lesson.rooms.isEmpty {
                Text("Ауд. " + lesson.rooms.joined(separator: ", "))
                    .font(.system(size: isSmall ? 12.5 : 14.5, weight: .medium))
                    .foregroundColor(secondaryColor)
                    .lineLimit(1)
            }

            if !isSmall && !lesson.teachers.isEmpty {
                Text(lesson.teachers.joined(separator: ", "))
                    .font(.system(size: 13.5))
                    .foregroundColor(secondaryColor)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            HStack(spacing: 5) {
                Text(timerPrefix)
                    .font(.system(size: isSmall ? 13 : 14.5, weight: .bold))
                    .foregroundColor(amberColor)
                    .lineLimit(1)
                if showLiveTimer && safeEnd > entry.date {
                    if #available(iOSApplicationExtension 16.0, *) {
                        Text(timerInterval: entry.date...safeEnd, countsDown: true)
                            .font(.system(size: isSmall ? 13 : 14.5, weight: .bold, design: .monospaced))
                            .foregroundColor(amberColor)
                            .multilineTextAlignment(.trailing)
                            .lineLimit(1)
                    } else {
                        Text(safeEnd, style: .timer)
                            .font(.system(size: isSmall ? 13 : 14.5, weight: .bold, design: .monospaced))
                            .foregroundColor(amberColor)
                            .multilineTextAlignment(.trailing)
                            .lineLimit(1)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .nhtkCardPadding(isSmall: isSmall)
    }
}

struct NextLessonWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextLessonWidget", provider: SingleLessonProvider()) { entry in
            SingleLessonWidgetView(entry: entry, isCurrentWidget: false)
        }
        .configurationDisplayName("Следующая пара")
        .description("Таймер до окончания текущей пары, перемены или начала следующей")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct CurrentLessonWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CurrentLessonWidget", provider: SingleLessonProvider()) { entry in
            SingleLessonWidgetView(entry: entry, isCurrentWidget: true)
        }
        .configurationDisplayName("Текущая пара")
        .description("Идущая пара, перемена или ближайшее занятие с живым таймером")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
