import Foundation

enum SessionMode: String, Codable, Sendable {
    case study, rest
}

enum SessionStatus: String, Codable, Sendable {
    case idle, running, paused
}

struct StudyInterval: Codable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable {
        case study, rest, paused, backgroundExcluded
    }

    let kind: Kind
    let startedAt: Date
    let endedAt: Date
    /// A one-based index into the planned breaks, including a pause during that break.
    let breakNumber: Int?
}

struct StudyTimeline: Codable, Equatable, Sendable {
    let timeZoneIdentifier: String
    private(set) var intervals: [StudyInterval] = []
    private(set) var plannedBreakSeconds: [TimeInterval] = []

    mutating func planBreak(duration: TimeInterval) {
        plannedBreakSeconds.append(duration)
    }

    mutating func append(_ kind: StudyInterval.Kind, from start: Date, to end: Date,
                         breakNumber: Int?) {
        guard end > start else { return }
        intervals.append(StudyInterval(kind: kind, startedAt: start, endedAt: end,
                                       breakNumber: breakNumber))
    }

    var isValid: Bool {
        !timeZoneIdentifier.isEmpty
            && plannedBreakSeconds.allSatisfy { $0.isFinite && $0 > 0 }
            && intervals.allSatisfy { interval in
                interval.startedAt.timeIntervalSinceReferenceDate.isFinite
                    && interval.endedAt.timeIntervalSinceReferenceDate.isFinite
                    && interval.endedAt > interval.startedAt
                    && (interval.breakNumber.map { $0 > 0 && $0 <= plannedBreakSeconds.count } ?? true)
            }
    }
}

/// The clock stores timestamps, never the number of UI refreshes.
struct StudySession: Codable, Equatable, Sendable {
    private(set) var id = UUID()
    private(set) var mode: SessionMode = .study
    private(set) var status: SessionStatus = .idle
    private(set) var startedAt: Date?
    private(set) var segmentStartedAt: Date?
    private(set) var accumulatedStudySeconds: TimeInterval = 0
    private(set) var studySecondsAtLastBreak: TimeInterval?
    private(set) var remainingRestSeconds: TimeInterval = 0
    private(set) var restDuration: TimeInterval = 600
    private(set) var breakCount = 0
    private(set) var studySuspendedInBackground = false
    // Both are absent in active sessions saved before interval tracking.
    private(set) var timeline: StudyTimeline?
    private(set) var intervalStartedAt: Date?

    var isActive: Bool { status != .idle }

    func studySeconds(at date: Date) -> TimeInterval {
        accumulatedStudySeconds + (mode == .study ? elapsed(at: date) : 0)
    }

    func workBlockSeconds(at date: Date) -> TimeInterval {
        guard mode == .study else { return 0 }
        return max(0, studySeconds(at: date) - (studySecondsAtLastBreak ?? 0))
    }

    mutating func restoreWorkBlockBaseline() {
        guard isActive, breakCount > 0, studySecondsAtLastBreak == nil else { return }
        guard mode == .study, let timeline,
              let lastBreak = timeline.intervals.lastIndex(where: { $0.breakNumber == breakCount }) else {
            // Prior archives without intervals can only identify the running segment.
            studySecondsAtLastBreak = accumulatedStudySeconds
            return
        }
        let secondsBeforeBreak = timeline.intervals[..<lastBreak].reduce(0.0) { total, interval in
            total + (interval.kind == .study ? interval.endedAt.timeIntervalSince(interval.startedAt) : 0)
        }
        studySecondsAtLastBreak = min(accumulatedStudySeconds, secondsBeforeBreak)
    }

    func restSeconds(at date: Date) -> TimeInterval {
        max(0, remainingRestSeconds - (mode == .rest ? elapsed(at: date) : 0))
    }

    var restDeadline: Date? {
        guard mode == .rest, status == .running, let segmentStartedAt else { return nil }
        return segmentStartedAt.addingTimeInterval(remainingRestSeconds)
    }

    mutating func start(at date: Date, timeZone: TimeZone = .current) {
        guard status != .running else { return }
        if status == .idle {
            self = StudySession()
            startedAt = date
            timeline = StudyTimeline(timeZoneIdentifier: timeZone.identifier)
            intervalStartedAt = date
        } else {
            recordInterval(endingAt: date)
        }
        status = .running
        segmentStartedAt = date
        studySuspendedInBackground = false
    }

    mutating func pause(at date: Date) {
        guard status == .running else { return }
        recordInterval(endingAt: date)
        checkpoint(at: date)
        status = .paused
        segmentStartedAt = nil
        studySuspendedInBackground = false
    }

    mutating func beginRest(duration: TimeInterval, at date: Date) {
        guard isActive, mode == .study, duration.isFinite, duration > 0 else { return }
        recordInterval(endingAt: date)
        checkpoint(at: date)
        studySecondsAtLastBreak = accumulatedStudySeconds
        mode = .rest
        status = .running
        restDuration = duration
        remainingRestSeconds = duration
        segmentStartedAt = date
        studySuspendedInBackground = false
        breakCount += 1
        timeline?.planBreak(duration: duration)
    }

    mutating func beginStudy(at date: Date) {
        guard isActive, mode == .rest else { return }
        recordInterval(endingAt: date)
        mode = .study
        status = .running
        remainingRestSeconds = 0
        segmentStartedAt = date
    }

    /// A finished break waits for an explicit resume; time away is never counted as study.
    @discardableResult
    mutating func completeRestIfNeeded(at date: Date) -> Bool {
        guard mode == .rest, status == .running, restSeconds(at: date) <= 0 else { return false }
        recordInterval(endingAt: restDeadline ?? date)
        mode = .study
        status = .paused
        remainingRestSeconds = 0
        segmentStartedAt = nil
        return true
    }

    mutating func enterBackground(at date: Date, countsStudy: Bool) {
        guard mode == .study, status == .running, !countsStudy, !studySuspendedInBackground else { return }
        recordInterval(endingAt: date)
        checkpoint(at: date)
        studySuspendedInBackground = true
        segmentStartedAt = nil
    }

    mutating func enterForeground(at date: Date) {
        guard studySuspendedInBackground else { return }
        recordInterval(endingAt: date)
        if mode == .study, status == .running { segmentStartedAt = date }
        studySuspendedInBackground = false
    }

    mutating func completedTimeline(at date: Date) -> StudyTimeline? {
        recordInterval(endingAt: date)
        return timeline
    }

    private mutating func recordInterval(endingAt date: Date) {
        guard let start = intervalStartedAt else { return }
        let kind: StudyInterval.Kind
        if status == .paused {
            kind = .paused
        } else if studySuspendedInBackground {
            kind = .backgroundExcluded
        } else {
            kind = mode == .study ? .study : .rest
        }

        let end = restDeadline.map { min(date, $0) } ?? date
        timeline?.append(kind, from: start, to: end, breakNumber: mode == .rest ? breakCount : nil)
        // A late tap after the deadline can precede the next timer refresh.
        if end < date {
            timeline?.append(.paused, from: end, to: date, breakNumber: nil)
        }
        intervalStartedAt = date
    }

    private func elapsed(at date: Date) -> TimeInterval {
        guard status == .running, let segmentStartedAt else { return 0 }
        return max(0, date.timeIntervalSince(segmentStartedAt))
    }

    private mutating func checkpoint(at date: Date) {
        if mode == .study {
            accumulatedStudySeconds = studySeconds(at: date)
        } else {
            remainingRestSeconds = restSeconds(at: date)
        }
        if status == .running { segmentStartedAt = date }
    }
}

enum StudyTimeText {
    static func clock(_ seconds: TimeInterval, roundingUp: Bool = false) -> String {
        let safe = seconds.isFinite ? min(max(0, seconds), 315_576_000_000) : 0
        let value = Int(roundingUp ? ceil(safe) : floor(safe))
        return String(format: "%02d:%02d:%02d", value / 3600, value / 60 % 60, value % 60)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let safe = seconds.isFinite ? min(max(0, seconds), 315_576_000_000) : 0
        let value = Int(safe)
        if value >= 3600 { return "\(value / 3600)時間\(value / 60 % 60)分" }
        if value >= 60 { return "\(value / 60)分\(value % 60)秒" }
        return "\(value)秒"
    }
}
