import Foundation

/// Модель одного занятия для виджетов (совместима со снапшотом из Flutter).
struct SharedLesson: Identifiable, Hashable {
    let id = UUID()
    let startMs: Double
    let endMs: Double
    let pair: Int?
    let subject: String
    let rooms: [String]
    let teachers: [String]

    var startDate: Date { Date(timeIntervalSince1970: startMs / 1000) }
    var endDate: Date { Date(timeIntervalSince1970: endMs / 1000) }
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

    /// Занятие, идущее прямо сейчас.
    func current(now: Date = Date()) -> SharedLesson? {
        today.first { now >= $0.startDate && now < $0.endDate }
    }

    /// Следующее предстоящее занятие.
    func next(now: Date = Date()) -> SharedLesson? {
        let inToday = today.first { $0.startDate > now }
        if let inToday { return inToday }
        return upcoming.first { $0.startDate > now }
    }

    /// Ближайшие N занятий.
    func nextLessons(now: Date = Date(), count: Int = 8) -> [SharedLesson] {
        var seen = Set<Double>()
        return (today + upcoming)
            .filter { $0.startDate > now }
            .filter { seen.insert($0.startMs).inserted }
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
        let lastSyncMs = root["lastSyncMs"] as? Double ?? 0
        return SharedSnapshot(
            group: root["group"] as? String,
            fullName: root["fullName"] as? String,
            lastSync: lastSyncMs > 0 ? Date(timeIntervalSince1970: lastSyncMs / 1000) : nil,
            today: today,
            upcoming: upcoming
        )
    }

    private static func parseLessons(_ array: [[String: Any]]) -> [SharedLesson] {
        array.map { o in
            SharedLesson(
                startMs: o["s"] as? Double ?? 0,
                endMs: o["e"] as? Double ?? 0,
                pair: o["p"] as? Int,
                subject: o["sub"] as? String ?? "",
                rooms: o["rooms"] as? [String] ?? [],
                teachers: o["teachers"] as? [String] ?? []
            )
        }
    }
}
