import Foundation

struct AlarmSound: Identifiable, Equatable, Sendable {
    let id: UInt32
    let name: String

    static let all: [AlarmSound] = [
        .init(id: 1151, name: "Beat"), .init(id: 1304, name: "Alert"),
        .init(id: 1309, name: "Glass"), .init(id: 1310, name: "Horn"),
        .init(id: 1313, name: "Bell"), .init(id: 1314, name: "Electronic"),
        .init(id: 1320, name: "Anticipate"), .init(id: 1327, name: "Minuet"),
        .init(id: 1328, name: "News Flash"), .init(id: 1330, name: "Sherwood Forest"),
        .init(id: 1333, name: "Telegraph"), .init(id: 1334, name: "Tiptoes"),
        .init(id: 1335, name: "Typewriter"), .init(id: 1336, name: "Update")
    ]
}

struct AppSettings: Codable, Equatable, Sendable {
    static let durationRange: ClosedRange<TimeInterval> = 1...86_399

    var restDuration: TimeInterval = 600
    private var configuredWorkDuration: TimeInterval?
    var alarmOn = true
    var vibrationOn = true
    var progressBarOn = true
    var countsStudyInBackground = true
    var notificationsOn = true
    var keepsScreenAwake = false
    var soundID: UInt32 = 1151

    var workDuration: TimeInterval {
        get { configuredWorkDuration ?? 50 * 60 }
        set { configuredWorkDuration = newValue }
    }

    var soundName: String { AlarmSound.all.first { $0.id == soundID }?.name ?? "Beat" }
}

struct StudyRecord: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let startedAt: Date
    let endedAt: Date
    let studySeconds: TimeInterval
    let breakCount: Int
    var timeline: StudyTimeline? = nil
}

struct StudyArchive: Codable, Equatable, Sendable {
    var schemaVersion = 2
    var settings = AppSettings()
    var session = StudySession()
    var totalStudySeconds: TimeInterval = 0
    var previousStudySeconds: TimeInterval = 0
    var records: [StudyRecord] = []

    @discardableResult
    mutating func finishSession(at date: Date) -> Bool {
        guard session.isActive else { return false }
        let seconds = session.studySeconds(at: date)
        let timeline = session.completedTimeline(at: date)
        previousStudySeconds = seconds
        totalStudySeconds += seconds
        records.insert(StudyRecord(id: session.id, startedAt: session.startedAt ?? date,
                                   endedAt: date, studySeconds: seconds,
                                   breakCount: session.breakCount, timeline: timeline), at: 0)
        session = StudySession()
        return true
    }

    mutating func resetHistory() {
        guard !session.isActive else { return }
        totalStudySeconds = 0
        previousStudySeconds = 0
        records = []
    }

    static func migrating(_ defaults: UserDefaults) -> StudyArchive {
        var archive = StudyArchive()
        let values = defaults.array(forKey: "studyTime") ?? []
        func number(_ value: Any?) -> Double? {
            guard let number = value as? NSNumber else { return nil }
            let value = number.doubleValue
            return value.isFinite && value >= 0 ? value : nil
        }
        if values.count > 0 { archive.previousStudySeconds = number(values[0]) ?? 0 }
        if values.count > 1 { archive.totalStudySeconds = number(values[1]) ?? 0 }
        let savedRest = [number(defaults.object(forKey: "maxValue")),
                         values.count > 2 ? number(values[2]) : nil]
            .compactMap { $0 }.first { AppSettings.durationRange.contains($0) }
        if let savedRest {
            archive.settings.restDuration = savedRest
        }
        func flag(_ key: String, fallback: Bool) -> Bool {
            defaults.object(forKey: key) == nil ? fallback : defaults.bool(forKey: key)
        }
        archive.settings.alarmOn = flag("isAlarmOn", fallback: true)
        archive.settings.vibrationOn = flag("isVibrationOn", fallback: true)
        archive.settings.progressBarOn = flag("isProgressBarOn", fallback: true)
        archive.settings.countsStudyInBackground = flag("isBackgroundActionOn", fallback: true)
        let sound = defaults.integer(forKey: "soundID")
        if sound >= 0, let match = AlarmSound.all.first(where: { Int($0.id) == sound }) {
            archive.settings.soundID = match.id
        }
        // Version 1 has no dated records. Preserve its totals without inventing dates.
        return archive
    }
}
