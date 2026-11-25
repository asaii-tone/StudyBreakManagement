import Foundation

struct StudyPeriodSummary: Identifiable, Equatable, Sendable {
    let start: Date
    let end: Date
    let studySeconds: TimeInterval
    let recordCount: Int
    let recordedDayCount: Int
    let breakCount: Int

    var id: Date { start }
    var interval: DateInterval { DateInterval(start: start, end: end) }
}

/// Version 2 records have a session total, not a timeline of study segments.
/// Attribute that total to the local date on which the session was finished.
struct StudyReports: Sendable {
    let calendar: Calendar
    private let records: [StudyRecord]
    private let byMonth: [Date: [StudyRecord]]
    private let byDay: [Date: [StudyRecord]]

    static var localCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .autoupdatingCurrent
        return calendar
    }

    init(records: [StudyRecord], calendar: Calendar = StudyReports.localCalendar) {
        self.calendar = calendar
        self.records = records.sorted {
            if $0.endedAt == $1.endedAt { return $0.id.uuidString < $1.id.uuidString }
            return $0.endedAt > $1.endedAt
        }
        byMonth = Dictionary(grouping: records) {
            calendar.dateInterval(of: .month, for: $0.endedAt)!.start
        }
        byDay = Dictionary(grouping: records) { calendar.startOfDay(for: $0.endedAt) }
    }

    func months(inYearContaining date: Date) -> [StudyPeriodSummary] {
        let year = calendar.dateInterval(of: .year, for: date)!
        return (0..<12).map { offset in
            let start = calendar.date(byAdding: .month, value: offset, to: year.start)!
            let end = calendar.date(byAdding: .month, value: 1, to: start)!
            return summary(start: start, end: end, records: byMonth[start] ?? [])
        }
    }

    func days(inMonthContaining date: Date) -> [StudyPeriodSummary] {
        let month = calendar.dateInterval(of: .month, for: date)!
        let count = calendar.range(of: .day, in: .month, for: date)!.count
        return (0..<count).map { offset in
            let start = calendar.date(byAdding: .day, value: offset, to: month.start)!
            let end = calendar.date(byAdding: .day, value: 1, to: start)!
            return summary(start: start, end: end, records: byDay[start] ?? [])
        }
    }

    func month(containing date: Date) -> StudyPeriodSummary {
        let interval = calendar.dateInterval(of: .month, for: date)!
        return summary(start: interval.start, end: interval.end, records: byMonth[interval.start] ?? [])
    }

    func records(in interval: DateInterval) -> [StudyRecord] {
        // DateInterval.contains includes both endpoints; report periods must be half-open.
        records.filter { $0.endedAt >= interval.start && $0.endedAt < interval.end }
    }

    func availableYears(containing today: Date) -> ClosedRange<Int> {
        let current = calendar.component(.year, from: today)
        let years = records.map { calendar.component(.year, from: $0.endedAt) }
        return min(current, years.min() ?? current)...max(current, years.max() ?? current)
    }

    private func summary(start: Date, end: Date, records: [StudyRecord]) -> StudyPeriodSummary {
        StudyPeriodSummary(start: start, end: end,
                           studySeconds: records.reduce(0) { $0 + $1.studySeconds },
                           recordCount: records.count,
                           recordedDayCount: Set(records.map { calendar.startOfDay(for: $0.endedAt) }).count,
                           breakCount: records.reduce(0) { $0 + $1.breakCount })
    }
}

enum StudyChartUnit: Equatable, Sendable {
    case seconds, minutes, hours

    init(maximumSeconds: TimeInterval) {
        self = maximumSeconds >= 3600 ? .hours : maximumSeconds >= 60 ? .minutes : .seconds
    }

    var label: String {
        switch self {
        case .seconds: "秒"
        case .minutes: "分"
        case .hours: "時間"
        }
    }

    func value(for seconds: TimeInterval) -> Double {
        switch self {
        case .seconds: seconds
        case .minutes: seconds / 60
        case .hours: seconds / 3600
        }
    }
}
