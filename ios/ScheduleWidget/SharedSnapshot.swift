import Foundation
import SwiftUI
import WidgetKit

/// Часовой пояс колледжа и форматирование дат/таймеров в часах и минутах.
enum WidgetTimeFormat {
    static let collegeTimeZone = TimeZone(identifier: "Asia/Novosibirsk") ?? .current

    static func hhmm(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.timeZone = collegeTimeZone
        fmt.dateFormat = "HH:mm"
        return fmt.string(from: date)
    }

    static func timeRange(_ lesson: SharedLesson) -> String {
        "\(hhmm(lesson.startDate))–\(hhmm(lesson.endDate))"
    }

    static func dayKey(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.timeZone = collegeTimeZone
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: date)
    }

    /// Человекочитаемая длительность в часах и минутах («1 ч 15 мин», «10 мин», «меньше 1 мин»).
    static func durationHm(_ seconds: TimeInterval) -> String {
        if seconds <= 0 { return "меньше 1 мин" }
        if seconds < 60 { return "меньше 1 мин" }
        let roundedMinutes = Int((seconds + 59.999) / 60.0)
        if roundedMinutes < 60 {
            return "\(roundedMinutes) мин"
        }
        let hours = roundedMinutes / 60
        let rest = roundedMinutes % 60
        if hours < 24 {
            return rest == 0 ? "\(hours) ч" : "\(hours) ч \(rest) мин"
        }
        let days = hours / 24
        let remH = hours % 24
        if remH == 0 {
            return days == 1 ? "1 день" : "\(days) дн."
        }
        return "\(days) дн. \(remH) ч"
    }
}

extension View {
    @ViewBuilder
    func nhtkWidgetBackground(_ color: Color) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(color, for: .widget)
        } else {
            ZStack {
                ContainerRelativeShape().fill(color)
                self
            }
        }
    }

    @ViewBuilder
    func nhtkCardPadding(isSmall: Bool) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.padding(isSmall ? 2 : 4)
        } else {
            self.padding(isSmall ? 12 : 15)
        }
    }
}

/// Модель одного занятия для виджетов (совместима со снапшотом из Flutter).
struct SharedLesson: Identifiable, Hashable {
    var id: String { "\(Int64(startMs))_\(Int64(endMs))_\(subject)" }
    let startMs: Double
    let endMs: Double
    let pair: Int?
    let subject: String
    let rooms: [String]
    let teachers: [String]
    let marks: [String]

    var startDate: Date { Date(timeIntervalSince1970: startMs / 1000.0) }
    var endDate: Date { Date(timeIntervalSince1970: endMs / 1000.0) }
}

/// Фаза учебного дня на момент `date`.
enum WidgetDayPhase {
    case inLesson(current: SharedLesson, nextAfter: SharedLesson?)
    case onBreak(previous: SharedLesson, next: SharedLesson)
    case beforeTodayLessons(next: SharedLesson)
    case futureDayLesson(next: SharedLesson)
    case none
}

/// Снапшот расписания, записанный приложением в контейнер App Group.
struct SharedSnapshot {
    static let appGroupId = "group.ru.nhtk.schedule.shared"
    static let fileName = "widget_snapshot.json"

    let group: String?
    let fullName: String?
    let lastSync: Date?
    let today: [SharedLesson]
    let upcoming: [SharedLesson]

    /// Все занятия сегодняшнего календарного дня в поясе колледжа.
    func effectiveTodayLessons(at now: Date) -> [SharedLesson] {
        let key = WidgetTimeFormat.dayKey(now)
        var seen = Set<String>()
        return (today + upcoming)
            .filter { WidgetTimeFormat.dayKey($0.startDate) == key }
            .filter { seen.insert($0.id).inserted }
            .sorted {
                if $0.startMs != $1.startMs { return $0.startMs < $1.startMs }
                return $0.endMs < $1.endMs
            }
    }

    /// Вычисляет текущую фазу (идёт пара / перемена / до пар / другой день / нет пар).
    func resolvePhase(at now: Date) -> WidgetDayPhase {
        let todayList = effectiveTodayLessons(at: now)
        let active = todayList
            .filter { now >= $0.startDate && now < $0.endDate }
            .max(by: { $0.endMs < $1.endMs })

        if let current = active {
            let nextAfter = todayList.first(where: { $0.startDate >= current.endDate })
            return .inLesson(current: current, nextAfter: nextAfter)
        }

        let lastEndedToday = todayList
            .filter { $0.endDate <= now }
            .max(by: { $0.endMs < $1.endMs })
        let nextToday = todayList
            .filter { $0.startDate > now }
            .min(by: { $0.startMs < $1.startMs })

        if let prev = lastEndedToday, let next = nextToday {
            return .onBreak(previous: prev, next: next)
        }

        if let next = nextToday {
            return .beforeTodayLessons(next: next)
        }

        let future = (today + upcoming)
            .filter { $0.startDate > now }
            .min(by: { $0.startMs < $1.startMs })
        if let future = future {
            return .futureDayLesson(next: future)
        }

        return .none
    }

    /// Ближайшие N занятий.
    func nextLessons(now: Date = Date(), count: Int = 8) -> [SharedLesson] {
        var seen = Set<String>()
        return (today + upcoming)
            .filter { $0.startDate > now }
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.startMs < $1.startMs }
            .prefix(count)
            .map { $0 }
    }

    /// Загрузка из App Group.
    static func load() -> SharedSnapshot? {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupId
        ) else { return nil }
        let url = container.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return parse(data: data)
    }

    static func parse(data: Data) -> SharedSnapshot? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        let today = parseLessons(root["today"] as? [[String: Any]] ?? [])
        let upcoming = parseLessons(root["upcoming"] as? [[String: Any]] ?? [])
        let lastSyncMs = (root["lastSyncMs"] as? NSNumber)?.doubleValue ?? 0
        let groupStr = (root["group"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let nameStr = (root["fullName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return SharedSnapshot(
            group: (groupStr?.isEmpty == false) ? groupStr : nil,
            fullName: (nameStr?.isEmpty == false) ? nameStr : nil,
            lastSync: lastSyncMs > 0 ? Date(timeIntervalSince1970: lastSyncMs / 1000.0) : nil,
            today: today,
            upcoming: upcoming
        )
    }

    private static func parseLessons(_ array: [[String: Any]]) -> [SharedLesson] {
        array.map { o in
            SharedLesson(
                startMs: (o["s"] as? NSNumber)?.doubleValue ?? 0,
                endMs: (o["e"] as? NSNumber)?.doubleValue ?? 0,
                pair: (o["p"] as? NSNumber)?.intValue,
                subject: (o["sub"] as? String) ?? "",
                rooms: (o["rooms"] as? [String]) ?? [],
                teachers: (o["teachers"] as? [String]) ?? [],
                marks: (o["marks"] as? [String]) ?? []
            )
        }
    }
}

/// Цвета системной темы приложения для расширения WidgetKit.
struct WidgetPalette {
    let dark: Bool
    var surface: Color { dark ? Color(white: 0.11) : .white }
    var elevated: Color { dark ? Color(white: 0.17) : Color(red: 0.95, green: 0.95, blue: 0.97) }
    var accent: Color {
        dark ? Color(red: 0.41, green: 0.67, blue: 1) : Color(red: 0, green: 0.36, blue: 0.76)
    }
    var subtle: Color {
        dark ? Color(red: 0.067, green: 0.169, blue: 0.275) : Color(red: 0.863, green: 0.922, blue: 1)
    }
}
