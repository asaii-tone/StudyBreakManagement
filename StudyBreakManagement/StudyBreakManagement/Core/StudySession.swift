import Foundation

enum SessionMode: String, Codable, Sendable {
    case study, rest
}

enum SessionStatus: String, Codable, Sendable {
    case idle, running, paused
}

/// The clock stores timestamps, never the number of UI refreshes.
struct StudySession: Codable, Equatable, Sendable {
    private(set) var id = UUID()
    private(set) var mode: SessionMode = .study
    private(set) var status: SessionStatus = .idle
    private(set) var startedAt: Date?
    private(set) var segmentStartedAt: Date?
    private(set) var accumulatedStudySeconds: TimeInterval = 0
    private(set) var remainingRestSeconds: TimeInterval = 0
    private(set) var restDuration: TimeInterval = 600
    private(set) var breakCount = 0
    private(set) var studySuspendedInBackground = false

    var isActive: Bool { status != .idle }

    func studySeconds(at date: Date) -> TimeInterval {
        accumulatedStudySeconds + (mode == .study ? elapsed(at: date) : 0)
    }

    func restSeconds(at date: Date) -> TimeInterval {
        max(0, remainingRestSeconds - (mode == .rest ? elapsed(at: date) : 0))
    }

    var restDeadline: Date? {
        guard mode == .rest, status == .running, let segmentStartedAt else { return nil }
        return segmentStartedAt.addingTimeInterval(remainingRestSeconds)
    }

    mutating func start(at date: Date) {
        guard status != .running else { return }
        if status == .idle {
            self = StudySession()
            startedAt = date
        }
        status = .running
        segmentStartedAt = date
        studySuspendedInBackground = false
    }

    mutating func pause(at date: Date) {
        guard status == .running else { return }
        checkpoint(at: date)
        status = .paused
        segmentStartedAt = nil
        studySuspendedInBackground = false
    }

    mutating func beginRest(duration: TimeInterval, at date: Date) {
        guard isActive, mode == .study, duration.isFinite, duration > 0 else { return }
        checkpoint(at: date)
        mode = .rest
        status = .running
        restDuration = duration
        remainingRestSeconds = duration
        segmentStartedAt = date
        studySuspendedInBackground = false
        breakCount += 1
    }

    mutating func beginStudy(at date: Date) {
        guard isActive, mode == .rest else { return }
        mode = .study
        status = .running
        remainingRestSeconds = 0
        segmentStartedAt = date
    }

    /// A finished break waits for an explicit resume; time away is never counted as study.
    @discardableResult
    mutating func completeRestIfNeeded(at date: Date) -> Bool {
        guard mode == .rest, status == .running, restSeconds(at: date) <= 0 else { return false }
        mode = .study
        status = .paused
        remainingRestSeconds = 0
        segmentStartedAt = nil
        return true
    }

    mutating func enterBackground(at date: Date, countsStudy: Bool) {
        guard mode == .study, status == .running, !countsStudy else { return }
        checkpoint(at: date)
        studySuspendedInBackground = true
        segmentStartedAt = nil
    }

    mutating func enterForeground(at date: Date) {
        guard studySuspendedInBackground else { return }
        if mode == .study, status == .running { segmentStartedAt = date }
        studySuspendedInBackground = false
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
